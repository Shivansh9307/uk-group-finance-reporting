<#
.SYNOPSIS
  Runs the two checks of the side-car deployment on one Analysis Services database and writes what happened, command by command.

.DESCRIPTION
  Analysis Services partitions, not Power BI incremental refresh. Run it on the test database after the month has been closed in
  the side-car SQL database (so that the rows of -Period are there to be read); it needs the service running and never stops it.

  Check 1, a failed month leaves nothing behind: AddMonth with a wrong -ExpectedRows must fail, remove the partition it added,
  and leave the partition list as it was.
  Check 2, a redeploy and the partitions closed since the TMDL was generated: add the month for real, redeploy with
  -KeepPartitions (the month must stay), then redeploy as the deploy tool does by default, with -P (the month goes).

  Every command is printed with its exit code and its output (the Tabular Editor banner and PowerShell error positions are left
  out, and the repository path is written as <repo>). The log is written to -Out. The test database ends as it started: the
  partitions of the TMDL, processed.

.PARAMETER Database
  Default UKGroupFinance_test.

.PARAMETER Period
  The closed month, default 202603.

.PARAMETER Rows
  The rows the month has in the side-car, for the correct AddMonth. Required.

.PARAMETER Out
  Default evidence\as\deploy_checks.txt.
#>
[CmdletBinding()]
param(
    [string] $Database = 'UKGroupFinance_test',
    [int] $Period = 202603,
    [Parameter(Mandatory)] [long] $Rows,
    [string] $Out = 'evidence\as\deploy_checks.txt'
)
$ErrorActionPreference = 'Continue'
$repo = Split-Path $PSScriptRoot -Parent
$log = New-Object System.Collections.Generic.List[string]
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('as_checks_' + [guid]::NewGuid().ToString('N'))
$envName = $Database -replace '^.*_', ''

function Write-Step([string] $shown, [scriptblock] $run) {
    $lines = & $run 2>&1 | ForEach-Object { "$_" }
    $code = $LASTEXITCODE
    $keep = $lines | Where-Object { $_.Trim() -ne '' -and $_ -notmatch '^\s*(At |\+ |CategoryInfo|FullyQualifiedErrorId|Tabular Editor 2|-----|Loading model)' }
    $log.Add("> $shown")
    $log.Add("  exit code $code")
    foreach ($l in $keep) { $log.Add('  ' + (($l -replace [regex]::Escape($repo), '<repo>') -replace [regex]::Escape(($repo -replace '\\', '/')), '<repo>').TrimEnd()) }
    $log.Add('')
}
function Invoke-Tool([string] $script, [string[]] $toolArgs) {
    & powershell.exe -NoProfile -File (Join-Path $PSScriptRoot $script) @toolArgs
}

$log.Add("# Checks on $Database, period $Period. Commands as run from the repository root; output as printed.")
$log.Add('')
Write-Step "tools\as_partitions.ps1 -Action List -Database $Database" { Invoke-Tool 'as_partitions.ps1' @('-Action', 'List', '-Database', $Database) }
$log.Add('# check 1: AddMonth with a wrong -ExpectedRows removes the partition it added')
Write-Step "tools\as_partitions.ps1 -Action AddMonth -Database $Database -Period $Period -ExpectedRows 1" {
    Invoke-Tool 'as_partitions.ps1' @('-Action', 'AddMonth', '-Database', $Database, '-Period', "$Period", '-ExpectedRows', '1') }
Write-Step "tools\as_partitions.ps1 -Action List -Database $Database" { Invoke-Tool 'as_partitions.ps1' @('-Action', 'List', '-Database', $Database) }
$log.Add('# check 2: a month closed after the TMDL was generated, and what a redeploy does to it')
Write-Step "tools\as_partitions.ps1 -Action AddMonth -Database $Database -Period $Period -ExpectedRows $Rows" {
    Invoke-Tool 'as_partitions.ps1' @('-Action', 'AddMonth', '-Database', $Database, '-Period', "$Period", '-ExpectedRows', "$Rows") }
Write-Step "tools\as_partitions.ps1 -Action List -Database $Database" { Invoke-Tool 'as_partitions.ps1' @('-Action', 'List', '-Database', $Database) }
Write-Step "tools\deploy_as.ps1 -Action Deploy -Environments $envName -KeepPartitions" {
    Invoke-Tool 'deploy_as.ps1' @('-Action', 'Deploy', '-Environments', $envName, '-KeepPartitions', '-OutDir', $tmp) }
Write-Step "tools\as_partitions.ps1 -Action List -Database $Database" { Invoke-Tool 'as_partitions.ps1' @('-Action', 'List', '-Database', $Database) }
Write-Step "tools\deploy_as.ps1 -Action Deploy -Environments $envName" {
    Invoke-Tool 'deploy_as.ps1' @('-Action', 'Deploy', '-Environments', $envName, '-OutDir', $tmp) }
Write-Step "tools\as_partitions.ps1 -Action List -Database $Database" { Invoke-Tool 'as_partitions.ps1' @('-Action', 'List', '-Database', $Database) }

$full = if ([IO.Path]::IsPathRooted($Out)) { $Out } else { Join-Path $repo $Out }
[IO.File]::WriteAllText($full, (($log -join "`n") + "`n"), (New-Object Text.UTF8Encoding $false))
if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
Write-Host "wrote $Out"
