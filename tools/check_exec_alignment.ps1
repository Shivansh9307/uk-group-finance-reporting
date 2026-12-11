<#
.SYNOPSIS
Measures the alignment of the executive summary's three panels on its cropped screenshot (design rule LAY-01).

.DESCRIPTION
For each panel (left edges 24, 440 and 856 on the 1280 x 720 page), finds where the ink starts in three bands: the
heading's title (y 184 to 204), the callout's value (y 256 to 312) and the first small card's label (y 320 to 338). Ink is
a pixel darker than luminance 160 on the white page. It also finds each callout value's baseline: the lowest row whose
ink count is at least 30% of the band's busiest row, so that a comma's tail is not taken for the baseline.

Pass: in each panel the three left edges are within 2 px of each other, and the three baselines are within 2 px of each
other. Distances are in page pixels (the capture's pixels divided by its scale, 2034 / 1280 for the committed captures).

Run from the repository root with Windows PowerShell 5.1:

  powershell.exe -NoProfile -File tools\check_exec_alignment.ps1 [-Image screenshots\01_executive_summary.png]

Writes evidence\report\exec_alignment.csv and exits 1 on a fail.
#>
param(
    [string] $Image = 'screenshots\01_executive_summary.png',
    [string] $Out = 'evidence\report\exec_alignment.csv'
)
Add-Type -AssemblyName System.Drawing
$bmp = [System.Drawing.Bitmap]::FromFile((Resolve-Path $Image).Path)
$k = $bmp.Width / 1280

function Test-Ink($c) { (0.299 * $c.R + 0.587 * $c.G + 0.114 * $c.B) -lt 160 }

# the first column, left to right, with ink between rows y0 and y1, searched from x0 to x1 (page pixels)
function Get-LeftEdge($x0, $x1, $y0, $y1) {
    for ($x = [int]($x0 * $k); $x -lt [int]($x1 * $k); $x++) {
        for ($y = [int]($y0 * $k); $y -lt [int]($y1 * $k); $y++) {
            if (Test-Ink $bmp.GetPixel($x, $y)) { return [math]::Round($x / $k, 1) }
        }
    }
    return $null
}

function Get-Baseline($x0, $x1, $y0, $y1) {
    $counts = @{}
    for ($y = [int]($y0 * $k); $y -lt [int]($y1 * $k); $y++) {
        $n = 0
        for ($x = [int]($x0 * $k); $x -lt [int]($x1 * $k); $x++) { if (Test-Ink $bmp.GetPixel($x, $y)) { $n++ } }
        $counts[$y] = $n
    }
    $max = ($counts.Values | Measure-Object -Maximum).Maximum
    if (-not $max) { return $null }
    $low = ($counts.Keys | Where-Object { $counts[$_] -ge 0.3 * $max } | Measure-Object -Maximum).Maximum
    return [math]::Round(($low + 1) / $k, 1)
}

$rows = @()
$fail = $false
$baselines = @()
foreach ($panel in @(@{ n = 1; x = 24 }, @{ n = 2; x = 440 }, @{ n = 3; x = 856 })) {
    $x = $panel.x
    $title = Get-LeftEdge ($x - 8) ($x + 200) 184 204
    $value = Get-LeftEdge ($x - 8) ($x + 200) 256 312
    $label = Get-LeftEdge ($x - 8) ($x + 120) 320 338
    $base = Get-Baseline $x ($x + 250) 256 312
    $baselines += $base
    $edges = @($title, $value, $label) | Where-Object { $_ -ne $null }
    $spread = if ($edges.Count -eq 3) { [math]::Round(($edges | Measure-Object -Maximum).Maximum - ($edges | Measure-Object -Minimum).Minimum, 1) } else { $null }
    $ok = ($spread -ne $null) -and ($spread -le 2)
    if (-not $ok) { $fail = $true }
    $rows += [pscustomobject]@{
        panel = $panel.n; title_left = $title; value_left = $value; first_label_left = $label
        left_spread = $spread; value_baseline = $base; result = $(if ($ok) { 'pass' } else { 'fail' })
    }
}
$bspread = [math]::Round(($baselines | Measure-Object -Maximum).Maximum - ($baselines | Measure-Object -Minimum).Minimum, 1)
$bok = $bspread -le 2
if (-not $bok) { $fail = $true }
$rows += [pscustomobject]@{
    panel = 'all'; title_left = ''; value_left = ''; first_label_left = ''
    left_spread = ''; value_baseline = "spread $bspread"; result = $(if ($bok) { 'pass' } else { 'fail' })
}
$bmp.Dispose()
$rows | Format-Table -AutoSize | Out-String -Width 200 | Write-Output
$csv = ($rows | ConvertTo-Csv -NoTypeInformation | ForEach-Object { $_ -replace '"', '' }) -join "`n"
$full = if ([IO.Path]::IsPathRooted($Out)) { $Out } else { Join-Path (Get-Location) $Out }
[IO.File]::WriteAllText($full, $csv + "`n", (New-Object System.Text.UTF8Encoding $false))
if ($fail) { exit 1 } else { exit 0 }
