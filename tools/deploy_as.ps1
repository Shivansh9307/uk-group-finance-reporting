<#
.SYNOPSIS
  Deploys the Analysis Services side-car model (model_as\) to three databases on one server, with Tabular Editor 2.

.DESCRIPTION
  This is Analysis Services partitioning on a local Tabular instance. It is not Power BI incremental refresh, and it
  needs no Power BI service, Azure or Fabric. The Analysis Services service must already be running: this script
  never starts, stops or reconfigures it.

  -Action Generate  reads the fiscal months the side-car fact holds (SQL, read only) and runs te\scripts\as_monthly_partitions.csx
                    on model_as\definition through tools\run_te_script.ps1, which writes the one partition per month into the
                    TMDL files. Run it when the set of months changes; the TMDL is committed.
  -Action Deploy    for each environment (dev, test, prod) runs
                      TabularEditor model_as\definition -D <server> <prefix>_<env> -O -C -P -E -W
                    -O overwrite an existing database, -C deploy the data source, -P deploy the partitions, -E return a
                    non-zero exit code when Analysis Services reports an error, -W warn about unprocessed objects. No roles
                    and no role members (-R and -M are left out: the model has none). Then it processes the database
                    (full refresh of every partition) through the Tabular Object Model.
  -Action All       Generate, then Deploy.

  All three databases read the same SQL database (the data source is part of the model). A real dev, test and prod would
  point at different SQL databases through -C connection-string substitution; with one side-car database there is
  nothing to substitute, so the three databases hold the same data. The point of the three is the deployment path.

  The log of each deployment is written to <OutDir>\deploy_<env>.txt with the repository path replaced by <repo>.

.PARAMETER Action
  Generate, Deploy or All. Default All.

.PARAMETER Environments
  Default dev,test,prod. The databases are named <Prefix>_<env>.

.PARAMETER Server
  The Analysis Services instance. Default localhost.

.PARAMETER Prefix
  Database name prefix. Default UKGroupFinance.

.PARAMETER SqlServer
  The SQL Server instance the periods are read from. Default localhost.

.PARAMETER SqlDatabase
  The side-car SQL database. Default UKGroupFinance_as.

.PARAMETER OutDir
  Where the deploy logs go. Default evidence\as.

.PARAMETER MaxPeriod
  Generate: leave out months after this period key (yyyypp). The committed TMDL is the starting set, `-MaxPeriod 202602`; without
  it every month the side-car fact holds gets a partition, including months closed since.

.PARAMETER KeepPartitions
  Leave out -P, so that the partitions already in the target database stay as they are. Use it for a database in which
  months have been closed since the TMDL was generated: with -P the partition list of the TMDL replaces the database's
  (tested on the test database, evidence\as\deploy_partition_flag_test.txt).

.EXAMPLE
  powershell.exe -NoProfile -File tools\deploy_as.ps1 -Action Deploy
#>
[CmdletBinding()]
param(
    [ValidateSet('Generate', 'Deploy', 'All')] [string] $Action = 'All',
    [string[]] $Environments = @('dev', 'test', 'prod'),
    [string] $Server = 'localhost',
    [string] $Prefix = 'UKGroupFinance',
    [string] $SqlServer = 'localhost',
    [string] $SqlDatabase = 'UKGroupFinance_as',
    [string] $OutDir = 'evidence\as',
    [int] $MaxPeriod = 0,
    [switch] $KeepPartitions,
    [string] $TabularEditor = 'TabularEditor'
)

$ErrorActionPreference = 'Stop'
$Environments = @($Environments | ForEach-Object { $_ -split ',' } | Where-Object { $_ })
$repo = Split-Path $PSScriptRoot -Parent
$definition = Join-Path $repo 'model_as\definition'
$out = if ([IO.Path]::IsPathRooted($OutDir)) { $OutDir } else { Join-Path $repo $OutDir }
New-Item -ItemType Directory -Force $out | Out-Null

function Get-SideCarPeriods {
    $cs = "Server=$SqlServer;Database=$SqlDatabase;Integrated Security=SSPI;Encrypt=False;TrustServerCertificate=True"
    $conn = New-Object System.Data.SqlClient.SqlConnection $cs
    $conn.Open()
    try {
        $cmd = $conn.CreateCommand()
        $cmd.CommandText = 'SELECT DISTINCT period_key FROM dw.fact_outturn WHERE @max = 0 OR period_key <= @max ORDER BY period_key'
        [void]$cmd.Parameters.AddWithValue('@max', $MaxPeriod)
        $r = $cmd.ExecuteReader()
        $keys = New-Object System.Collections.Generic.List[string]
        while ($r.Read()) { $keys.Add([string]$r.GetInt32(0)) }
        $r.Close()
        return $keys
    }
    finally { $conn.Close() }
}

function Hide-Paths([string] $text) {
    return ($text -replace [regex]::Escape($repo), '<repo>' -replace [regex]::Escape(($repo -replace '\\', '/')), '<repo>')
}

if ($Action -in 'Generate', 'All') {
    $periods = Get-SideCarPeriods
    if ($periods.Count -eq 0) { throw "$SqlDatabase holds no fact rows." }
    Write-Host ("Generate: {0} fiscal months, {1} to {2}" -f $periods.Count, $periods[0], $periods[$periods.Count - 1])
    $env:UKFR_AS_PERIODS = ($periods -join ',')
    $gen = & powershell.exe -NoProfile -File (Join-Path $PSScriptRoot 'run_te_script.ps1') `
        -Definition $definition -Script (Join-Path $repo 'te\scripts\as_monthly_partitions.csx') 2>&1 | ForEach-Object { "$_" }
    $genCode = $LASTEXITCODE
    $gen | ForEach-Object { Write-Host $_ }
    # the result of the run, so that a claim about it (for example "no file changed") has a file behind it
    $name = if ($MaxPeriod -gt 0) { "generate_$MaxPeriod.txt" } else { 'generate.txt' }
    $head = "# tools\deploy_as.ps1 -Action Generate" + $(if ($MaxPeriod -gt 0) { " -MaxPeriod $MaxPeriod" } else { '' }) + "`n# exit code $genCode`n"
    $body = Hide-Paths (($gen | Where-Object { $_ -ne '' }) -join "`n")
    [IO.File]::WriteAllText((Join-Path $out $name), ($head + $body + "`n"), (New-Object Text.UTF8Encoding $false))
    if ($genCode -ne 0) { throw "run_te_script.ps1 failed with exit code $genCode" }
}

if ($Action -in 'Deploy', 'All') {
    $svc = Get-Service MSSQLServerOLAPService -ErrorAction Stop
    if ($svc.Status -ne 'Running') { throw "MSSQLServerOLAPService is $($svc.Status). Starting it needs an elevated shell; ask the owner of the machine." }
    foreach ($e in $Environments) {
        $db = "${Prefix}_$e"
        Write-Host "Deploy: $db"
        $flags = if ($KeepPartitions) { @('-O', '-C', '-E', '-W') } else { @('-O', '-C', '-P', '-E', '-W') }
        $log = & $TabularEditor $definition -D $Server $db @flags 2>&1 | ForEach-Object { "$_" }
        $code = $LASTEXITCODE
        # the warning -W prints for every partition that has no data yet is folded into one line with the count
        $unprocessed = @($log | Where-Object { $_ -match 'Unprocessed object' }).Count
        $kept = @($log | Where-Object { $_ -notmatch 'Unprocessed object' })
        if ($unprocessed -gt 0) { $kept += "Information: $unprocessed unprocessed objects (NoData): the tables and partitions before the first process" }
        $text = Hide-Paths (($kept -join "`n") + "`n")
        $text = "# TabularEditor <repo>\model_as\definition -D $Server $db $($flags -join ' ')`n# exit code $code`n" + $text
        $logFile = Join-Path $out "deploy_$e.txt"
        [IO.File]::WriteAllText($logFile, ($text -replace "`r`n", "`n"), (New-Object Text.UTF8Encoding $false))
        $kept | Select-Object -Last 8 | ForEach-Object { Write-Host "  $_" }
        if ($code -ne 0) { throw "TabularEditor deploy of $db exited with code $code" }
        $processed = & powershell.exe -NoProfile -File (Join-Path $PSScriptRoot 'as_partitions.ps1') -Action Process -Server $Server -Database $db
        if ($LASTEXITCODE -ne 0) { throw "processing $db failed" }
        $processed | ForEach-Object { Write-Host $_ }
        [IO.File]::AppendAllText($logFile, "# process: " + ($processed -join " ") + "`n", (New-Object Text.UTF8Encoding $false))
    }
}
