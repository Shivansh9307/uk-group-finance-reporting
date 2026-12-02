<#
.SYNOPSIS
  Processes, lists and extends the monthly partitions of the Analysis Services side-car model.

.DESCRIPTION
  Analysis Services partitions on a local Tabular instance (service MSSQLServerOLAPService): not Power BI incremental
  refresh. Run with Windows PowerShell 5.1: the Tabular Object Model library is a .NET Framework build and is loaded from the
  Tabular Editor 2 folder; the DMV queries use ADOMD.NET. The script never starts or stops the service.

  -Action Process   full refresh of every table of the database (all partitions), then SaveChanges.
  -Action List      one row per partition of 'Fact Outturn': name, state, last processed (UTC), rows. Written to -Out as a
                    CSV (and printed). The rows come from the storage DMV $SYSTEM.DISCOVER_STORAGE_TABLE_COLUMN_SEGMENTS,
                    one row count per partition (taken from the first column of the table), not from a model query.
  -Action AddMonth  adds the partition P<yyyypp> for -Period to 'Fact Outturn' with the same query as te\scripts\
                    as_monthly_partitions.csx, processes it, and checks that it holds -ExpectedRows rows (when given).
                    Refuses a partition that already exists, so a month is added once. When processing fails or the row
                    count is wrong, the partition is removed again (the script says so) and the script fails: the month
                    is then not in the model, and the same command can be run again.

.PARAMETER Action
  Process, List or AddMonth.

.PARAMETER Server
  Analysis Services instance. Default localhost.

.PARAMETER Database
  The Analysis Services database name, for example UKGroupFinance_prod.

.PARAMETER Period
  AddMonth: the period key yyyypp.

.PARAMETER ExpectedRows
  AddMonth: the number of rows the partition must hold after processing.

.PARAMETER Out
  List: the CSV to write. Default none (print only).

.PARAMETER TomDir
  Folder holding Microsoft.AnalysisServices.Tabular.dll. The Tabular Editor 2 folder when omitted.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [ValidateSet('Process', 'List', 'AddMonth')] [string] $Action,
    [string] $Server = 'localhost',
    [Parameter(Mandatory)] [string] $Database,
    [int] $Period = 0,
    [long] $ExpectedRows = -1,
    [string] $Out = '',
    [string] $TomDir = ''
)

$ErrorActionPreference = 'Stop'
$TableName = 'Fact Outturn'
$SourceName = 'SideCarSql'
$Columns = 'release_key, current_department_key, account_key, period_key, amount_delta, revision_no'
$View = 'dw.v_as_fact_outturn'

if (-not $TomDir) { $TomDir = Split-Path (Get-Command TabularEditor).Source }
Add-Type -Path (Join-Path $TomDir 'Microsoft.AnalysisServices.Core.dll')
Add-Type -Path (Join-Path $TomDir 'Microsoft.AnalysisServices.Tabular.dll')
$adomd = 'C:\Program Files\Microsoft.NET\ADOMD.NET\160\Microsoft.AnalysisServices.AdomdClient.dll'
Add-Type -Path $adomd

function Get-Rows([string] $query) {
    $c = New-Object Microsoft.AnalysisServices.AdomdClient.AdomdConnection("Data Source=$Server;Catalog=$Database")
    $c.Open()
    try {
        $cmd = $c.CreateCommand()
        $cmd.CommandText = $query
        $r = $cmd.ExecuteReader()
        $rows = New-Object System.Collections.Generic.List[object]
        while ($r.Read()) {
            $row = [ordered]@{}
            for ($i = 0; $i -lt $r.FieldCount; $i++) { $row[$r.GetName($i)] = $r.GetValue($i) }
            $rows.Add([pscustomobject]$row)
        }
        $r.Close()
        return $rows
    }
    finally { $c.Close() }
}

function Get-PartitionRows {
    # Row count of each partition of the fact: the segments of the fact's first column, summed by partition.
    $segments = Get-Rows ('SELECT TABLE_ID, COLUMN_ID, PARTITION_NAME, RECORDS_COUNT FROM $SYSTEM.DISCOVER_STORAGE_TABLE_COLUMN_SEGMENTS ' +
        "WHERE DIMENSION_NAME = '$TableName'")
    $firstColumn = ($segments | Where-Object { $_.COLUMN_ID -notlike 'RowNumber*' } | Select-Object -First 1).COLUMN_ID
    $counts = @{}
    foreach ($s in ($segments | Where-Object { $_.COLUMN_ID -eq $firstColumn })) {
        $name = [string]$s.PARTITION_NAME
        $counts[$name] = [long]($counts[$name]) + [long]$s.RECORDS_COUNT
    }
    return $counts
}

$srv = New-Object Microsoft.AnalysisServices.Tabular.Server
$srv.Connect("Data Source=$Server")
try {
    $db = $srv.Databases.FindByName($Database)
    if (-not $db) { throw "No database '$Database' on $Server." }
    $table = $db.Model.Tables[$TableName]

    switch ($Action) {
        'Process' {
            $t0 = Get-Date
            $db.Model.RequestRefresh([Microsoft.AnalysisServices.Tabular.RefreshType]::Full)
            $db.Model.SaveChanges() | Out-Null
            $secs = [math]::Round(((Get-Date) - $t0).TotalSeconds, 1)
            Write-Host ("Processed {0}: {1} partitions of {2}, {3} s" -f $Database, $table.Partitions.Count, $TableName, $secs)
        }
        'List' {
            $db.Refresh()
            $counts = Get-PartitionRows
            $rows = foreach ($p in ($table.Partitions | Sort-Object Name)) {
                [pscustomobject][ordered]@{
                    partition      = $p.Name
                    state          = [string]$p.State
                    last_processed = $p.RefreshedTime.ToUniversalTime().ToString('yyyy-MM-dd HH:mm:ss')
                    rows           = [long]$counts[$p.Name]
                }
            }
            Write-Host ("{0}: {1} partitions, {2} rows" -f $Database, @($rows).Count, (($rows | Measure-Object rows -Sum).Sum))
            if ($Out) {
                $lines = @('partition,state,last_processed_utc,rows') + ($rows | ForEach-Object { "{0},{1},{2},{3}" -f $_.partition, $_.state, $_.last_processed, $_.rows })
                $full = if ([IO.Path]::IsPathRooted($Out)) { $Out } else { Join-Path (Get-Location) $Out }
                New-Item -ItemType Directory -Force (Split-Path $full) | Out-Null
                [IO.File]::WriteAllText($full, (($lines -join "`n") + "`n"), (New-Object Text.UTF8Encoding $false))
                Write-Host "wrote $Out"
            }
        }
        'AddMonth' {
            if ($Period -le 0) { throw '-Period is required for AddMonth.' }
            $year = [math]::Floor($Period / 100); $pp = $Period % 100
            if ($year -lt 2000 -or $year -gt 2100 -or $pp -gt 12) { throw "$Period is not a period key (yyyypp, pp 00 to 12)." }
            $name = "P$Period"
            if ($table.Partitions.Find($name)) { throw "Partition $name already exists in ${Database}: a month is added once." }
            $p = New-Object Microsoft.AnalysisServices.Tabular.Partition
            $p.Name = $name
            $p.Mode = [Microsoft.AnalysisServices.Tabular.ModeType]::Import
            $src = New-Object Microsoft.AnalysisServices.Tabular.QueryPartitionSource
            $src.DataSource = $db.Model.DataSources[$SourceName]
            $src.Query = "SELECT $Columns FROM $View WHERE period_key = $Period"
            $p.Source = $src
            $added = $false
            try {
                $table.Partitions.Add($p)
                $db.Model.SaveChanges() | Out-Null
                $added = $true
                $p.RequestRefresh([Microsoft.AnalysisServices.Tabular.RefreshType]::Full)
                $db.Model.SaveChanges() | Out-Null
                $db.Refresh()
                $counts = Get-PartitionRows
                $n = [long]$counts[$name]
                Write-Host ("Added and processed {0} in {1}: {2} rows (state {3})" -f $name, $Database, $n, $table.Partitions[$name].State)
                if ($ExpectedRows -ge 0 -and $n -ne $ExpectedRows) { throw "Partition $name holds $n rows, expected $ExpectedRows." }
            }
            catch {
                $reason = $_.Exception.Message
                # a failure after the partition was added (processing, or the row count) must not leave a half-added month behind
                if ($added) {
                    try {
                        $db.Refresh()
                        $t = $db.Model.Tables[$TableName]
                        $x = $t.Partitions.Find($name)
                        if ($x) { $t.Partitions.Remove($x) | Out-Null; $db.Model.SaveChanges() | Out-Null }
                        Write-Host "Removed partition $name again after the failure."
                    }
                    catch { Write-Host "Could not remove partition ${name}: $($_.Exception.Message)" }
                }
                throw $reason
            }
        }
    }
}
finally { $srv.Disconnect() }
