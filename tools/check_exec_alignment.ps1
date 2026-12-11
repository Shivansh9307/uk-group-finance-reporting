<#
.SYNOPSIS
Checks the alignment of the executive summary's three panels (design rule LAY-01): in the report files and on the capture.

.DESCRIPTION
Two checks, both needed to pass.

Files: for each panel, the x position of its heading card, its callout and its first small card, read from each visual's
visual.json (read only). The three must be identical.

Drawn: on the cropped capture, for each panel (left edges 24, 440 and 856 on the 1280 x 720 page), where the ink starts in
three bands: the heading's title (y 184 to 204), the callout's value (y 256 to 312) and the first small card's label (y 320
to 338). Ink is a pixel darker than luminance 160 on the white page. It also finds each callout value's baseline, over the
callout's own width (168 px, so the status word beside it is left out): the lowest row whose ink count is at least 30% of
the band's busiest row, so that a comma's tail is not taken for the baseline. Pass: in each panel the three left edges are
within 3 px of each other, and the three baselines are within 3 px of each other.

Why 3 px and not 2 (review of 2026-12-11): with identical positions in the files, what is left is where each glyph's ink
starts inside its box. Panel 1's value starts with a hyphen, whose ink starts about 1.2 px to the right of a pound sign's,
so its drawn spread was 2.5 px with every box at x 24. The files check catches a box that is out of place; the drawn check
catches padding that differs between visuals. Distances are in page pixels, measured on the committed capture (taken at
scale 2 and cropped to the canvas, 2034 px wide for the 1280 px page, so 3 page px is about 4.8 capture px).

Run from the repository root with Windows PowerShell 5.1:

  powershell.exe -NoProfile -File tools\check_exec_alignment.ps1 [-Image screenshots\01_executive_summary.png]

Writes evidence\report\exec_alignment.csv and exits 1 on a fail.
#>
param(
    [string] $Image = 'screenshots\01_executive_summary.png',
    [string] $Out = 'evidence\report\exec_alignment.csv',
    [string] $PageDir = 'model\UKGroupFinance.Report\definition\pages\5393f0f5d397e4d8'
)
$Tolerance = 3
Add-Type -AssemblyName System.Drawing
$bmp = [System.Drawing.Bitmap]::FromFile((Resolve-Path $Image).Path)
$k = $bmp.Width / 1280

function Test-Ink($c) { (0.299 * $c.R + 0.587 * $c.G + 0.114 * $c.B) -lt 160 }

# the x position of a visual in the report files
function Get-FileX($name) {
    $path = Join-Path $PageDir "visuals\$name\visual.json"
    if (-not (Test-Path $path)) { return $null }
    $json = [IO.File]::ReadAllText((Resolve-Path $path).Path) | ConvertFrom-Json
    return [double]$json.position.x
}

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
$panels = @(
    @{ n = 1; x = 24; visuals = @('p1_head', 'p1_variance', 'p1_pct') },
    @{ n = 2; x = 440; visuals = @('p2_head', 'p2_variance', 'p2_pct') },
    @{ n = 3; x = 856; visuals = @('p3_head', 'p3_outturn', 'p3_del') }
)
foreach ($panel in $panels) {
    $x = $panel.x
    $fileX = @($panel.visuals | ForEach-Object { Get-FileX $_ })
    $filesOk = ($fileX.Count -eq 3) -and ($fileX -notcontains $null) -and (@($fileX | Sort-Object -Unique).Count -eq 1)
    $title = Get-LeftEdge ($x - 8) ($x + 200) 184 204
    $value = Get-LeftEdge ($x - 8) ($x + 160) 256 312
    $label = Get-LeftEdge ($x - 8) ($x + 120) 320 338
    $base = Get-Baseline $x ($x + 160) 256 312
    $baselines += $base
    $edges = @($title, $value, $label) | Where-Object { $_ -ne $null }
    $spread = if ($edges.Count -eq 3) { [math]::Round(($edges | Measure-Object -Maximum).Maximum - ($edges | Measure-Object -Minimum).Minimum, 1) } else { $null }
    $drawnOk = ($spread -ne $null) -and ($spread -le $Tolerance)
    $ok = $filesOk -and $drawnOk
    if (-not $ok) { $fail = $true }
    $rows += [pscustomobject]@{
        panel = $panel.n; file_x = ($fileX -join ' '); files = $(if ($filesOk) { 'identical' } else { 'differ' })
        title_left = $title; value_left = $value; first_label_left = $label
        left_spread = $spread; value_baseline = $base; result = $(if ($ok) { 'pass' } else { 'fail' })
    }
}
$bspread = [math]::Round(($baselines | Measure-Object -Maximum).Maximum - ($baselines | Measure-Object -Minimum).Minimum, 1)
$bok = $bspread -le $Tolerance
if (-not $bok) { $fail = $true }
$rows += [pscustomobject]@{
    panel = 'all'; file_x = ''; files = ''; title_left = ''; value_left = ''; first_label_left = ''
    left_spread = ''; value_baseline = "spread $bspread"; result = $(if ($bok) { 'pass' } else { 'fail' })
}
$bmp.Dispose()
$rows | Format-Table -AutoSize | Out-String -Width 200 | Write-Output
$csv = ($rows | ConvertTo-Csv -NoTypeInformation | ForEach-Object { $_ -replace '"', '' }) -join "`n"
$full = if ([IO.Path]::IsPathRooted($Out)) { $Out } else { Join-Path (Get-Location) $Out }
[IO.File]::WriteAllText($full, $csv + "`n", (New-Object System.Text.UTF8Encoding $false))
if ($fail) { exit 1 } else { exit 0 }
