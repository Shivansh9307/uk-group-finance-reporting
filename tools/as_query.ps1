<#
.SYNOPSIS
  Runs a DAX query file against a database of the Analysis Services side-car and writes the result to a CSV.

.DESCRIPTION
  tools\run_dax.ps1 finds the engine of an open Power BI Desktop window, so it cannot reach a stand-alone Analysis Services
  instance. This script connects to the instance with ADOMD.NET (Windows PowerShell 5.1) and writes the columns under the
  headers the engine returns (for example `Fiscal Period[Financial Year]` and `[Outturn]`). Numbers are written with the
  invariant culture and every decimal place the engine returns, so a comparison with SQL is exact. Lines of the file that start
  with `--` are comments for the reader and are sent as they are.

.PARAMETER Query
  The .dax file.

.PARAMETER Out
  The CSV to write.

.PARAMETER Database
  The Analysis Services database name.

.PARAMETER Server
  The instance. Default localhost.

.EXAMPLE
  powershell.exe -NoProfile -File tools\as_query.ps1 -Query model_as\queries\outturn_by_fiscal_year.dax -Database UKGroupFinance_prod -Out evidence\as\prod_outturn_by_year.csv
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $Query,
    [Parameter(Mandatory)] [string] $Out,
    [Parameter(Mandatory)] [string] $Database,
    [string] $Server = 'localhost'
)
$ErrorActionPreference = 'Stop'
Add-Type -Path 'C:\Program Files\Microsoft.NET\ADOMD.NET\160\Microsoft.AnalysisServices.AdomdClient.dll'
$text = [IO.File]::ReadAllText((Resolve-Path $Query).Path)
$inv = [Globalization.CultureInfo]::InvariantCulture
$c = New-Object Microsoft.AnalysisServices.AdomdClient.AdomdConnection("Data Source=$Server;Catalog=$Database")
$c.Open()
try {
    $cmd = $c.CreateCommand()
    $cmd.CommandText = $text
    $r = $cmd.ExecuteReader()
    $names = for ($i = 0; $i -lt $r.FieldCount; $i++) { $r.GetName($i) }
    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add((($names | ForEach-Object { '"' + ($_ -replace '"', '""') + '"' }) -join ','))
    while ($r.Read()) {
        $cells = for ($i = 0; $i -lt $r.FieldCount; $i++) {
            $v = $r.GetValue($i)
            if ($null -eq $v) { '' }
            elseif ($v -is [decimal] -or $v -is [double]) { ([decimal]$v).ToString('0.####', $inv) }
            elseif ($v -is [IFormattable]) { $v.ToString($null, $inv) }
            else { '"' + (([string]$v) -replace '"', '""') + '"' }
        }
        $lines.Add(($cells -join ','))
    }
    $r.Close()
}
finally { $c.Close() }
$full = if ([IO.Path]::IsPathRooted($Out)) { $Out } else { Join-Path (Get-Location) $Out }
New-Item -ItemType Directory -Force (Split-Path $full) | Out-Null
[IO.File]::WriteAllText($full, (($lines -join "`n") + "`n"), (New-Object Text.UTF8Encoding $false))
Write-Host ("{0}: {1} rows" -f $Database, ($lines.Count - 1))
