<#
.SYNOPSIS
Builds an Excel workbook with PivotTables over the model that is open in Power BI Desktop, and checks every cell against
the expected values of two DAX tests.

.DESCRIPTION
Excel reads the model the way any Excel user would: an OLE DB connection (the MSOLAP provider) to the local Analysis
Services engine that Power BI Desktop starts for the open model, and a PivotTable over its cube. The server and the
database are read at run time (the msmdsrv.exe child of the PBIDesktop.exe whose window title matches -WindowTitle, the
way tools/run_dax.ps1 finds it); nothing about the engine is written in this file.

Two PivotTables are built, on two sheets:

  Outturn  rows Department Number and Department (current structure), columns Financial Year, values [Outturn].
           Every cell is checked against tests/expected/720_outturn_by_year_department.csv, the expected values of DAX
           test 720, which are written by a SQL query over dw.fact_outturn.
  Plan     rows Spending Review Group and Plan Source Code, columns Financial Year, values [Plan].
           Every cell is checked against tests/expected/722_plan_by_year_group_source.csv (DAX test 722, SQL over
           dw.fact_plan).

The check reads the cells back from the sheet. A cell counts as equal when the two figures differ by less than 0.00005
(four decimals, the precision of the amounts; Excel holds a double). A cell that only one side has is a failure. The
result is written as one row per cell to -CellsCsv, and the counts are printed.

With -Screenshot the Excel window is captured and cropped to the grid of the Outturn sheet: no title bar and no ribbon,
so the image holds neither a file path nor an account name.

Run from the repository root, with the model open in Desktop and its data refreshed (tools\run_dax.ps1 -Refresh), using
Windows PowerShell 5.1:

  powershell.exe -NoProfile -File tools\build_excel_pivot.ps1 -Screenshot screenshots\14_excel_pivot.png -CellsCsv evidence\excel\pivot_cells.csv

.PARAMETER WindowTitle
Wildcard matched against the Desktop window title. Default UKGroupFinance*.

.PARAMETER Workbook
Where to save the workbook. Default: a temporary file that is deleted at the end.

.PARAMETER CellsCsv
The cell-by-cell comparison, one row per cell.

.PARAMETER Screenshot
A PNG of the Outturn sheet's grid.

.PARAMETER ExpectedDir
The folder of expected values. Default tests\expected.

.PARAMETER KeepOpen
Leave Excel open at the end (it is closed by default; the script closes only the Excel it started).

.PARAMETER TomDir
Folder with Microsoft.AnalysisServices.Tabular.dll (the Tabular Editor 2 folder when omitted).

.PARAMETER Zoom
Zoom of the window for the screenshot, per cent. Default 70, so that the nine years of the Outturn sheet fit.

.PARAMETER CropX
.PARAMETER CropY
.PARAMETER CropWidth
.PARAMETER CropHeight
The rectangle of the window capture that holds the grid (below the title bar, left of the scroll bar, above the sheet
tabs). The defaults were read off a capture of the maximised window on a 1920 x 1080 screen at 150 per cent scaling.
#>
param(
    [string]$WindowTitle = "UKGroupFinance*",
    [string]$Workbook = "",
    [string]$CellsCsv = "",
    [string]$Screenshot = "",
    [string]$ExpectedDir = "tests\expected",
    [switch]$KeepOpen,
    [string]$TomDir = "",
    [int]$CropX = 12,
    [int]$CropY = 46,
    [int]$CropWidth = 1888,
    [int]$CropHeight = 962,
    [int]$Zoom = 70
)
$ErrorActionPreference = "Stop"
# Excel and .NET resolve a relative path against their own working directory: make every path absolute first
foreach ($n in @("Workbook", "CellsCsv", "Screenshot", "ExpectedDir")) {
    $v = Get-Variable -Name $n -ValueOnly
    if ($v) { Set-Variable -Name $n -Value ([IO.Path]::GetFullPath((Join-Path (Get-Location).Path $v))) }
}
if ($PSVersionTable.PSEdition -eq "Core") { throw "Run this script with Windows PowerShell 5.1 (powershell.exe), not pwsh." }

# --- find the engine of the open model, as tools/run_dax.ps1 does -------------------------------------------------
if (-not $TomDir) {
    $te = Get-Command TabularEditor.exe -ErrorAction SilentlyContinue
    if ($te) { $TomDir = Split-Path $te.Source }
}
if (-not $TomDir -or -not (Test-Path (Join-Path $TomDir "Microsoft.AnalysisServices.Tabular.dll"))) {
    throw "Microsoft.AnalysisServices.Tabular.dll not found. Pass -TomDir with the Tabular Editor 2 folder."
}
$desktops = @(Get-Process PBIDesktop -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -like $WindowTitle })
if ($desktops.Count -eq 0) { throw "No Power BI Desktop window with a title like '$WindowTitle' is open." }
if ($desktops.Count -gt 1) { throw "$($desktops.Count) Desktop windows match '$WindowTitle'. Pass a more specific -WindowTitle." }
$desktop = $desktops[0]
$engine = Get-CimInstance Win32_Process -Filter "Name='msmdsrv.exe'" | Where-Object { $_.ParentProcessId -eq $desktop.Id } | Select-Object -First 1
if (-not $engine) { throw "Desktop (PID $($desktop.Id)) has no Analysis Services engine yet. Wait for the model to load." }
$port = Get-NetTCPConnection -OwningProcess $engine.ProcessId -State Listen | Select-Object -ExpandProperty LocalPort -Unique | Select-Object -First 1
if (-not $port) { throw "Could not find the listening port of the engine (PID $($engine.ProcessId))." }
$server = "localhost:$port"
Add-Type -Path (Join-Path $TomDir "Microsoft.AnalysisServices.Core.dll")
Add-Type -Path (Join-Path $TomDir "Microsoft.AnalysisServices.Tabular.dll")
$tom = New-Object Microsoft.AnalysisServices.Tabular.Server
$tom.Connect($server)
try {
    if ($tom.Databases.Count -ne 1) { throw "Expected one database on $server, found $($tom.Databases.Count)." }
    $database = $tom.Databases[0].Name
}
finally { $tom.Disconnect() }
Write-Host "engine $server, database found"

# --- expected values -----------------------------------------------------------------------------------------------
function Get-Norm([object]$v) {
    # a department number can come back from the sheet as a number: compare it as three digits
    if ($null -eq $v) { return "" }
    if ($v -is [double]) { return ("{0:000}" -f $v) }
    $s = ([string]$v).Trim()
    if ($s -match '^\d{1,3}$') { return $s.PadLeft(3, '0') }
    return $s
}
function Read-Expected([string]$file, [string[]]$keyCols, [string]$valueCol) {
    $map = @{}
    foreach ($r in (Import-Csv $file)) {
        $key = (($keyCols | ForEach-Object { Get-Norm $r.$_ }) -join "|") + "|" + $r.'Financial Year'
        $map[$key] = [decimal]::Parse($r.$valueCol, [Globalization.CultureInfo]::InvariantCulture)
    }
    return $map
}
$exp720 = Join-Path $ExpectedDir "720_outturn_by_year_department.csv"
$exp722 = Join-Path $ExpectedDir "722_plan_by_year_group_source.csv"
foreach ($f in @($exp720, $exp722)) { if (-not (Test-Path $f)) { throw "Expected file not found: $f (run from the repository root)." } }
$expOutturn = Read-Expected $exp720 @("Department Number") "outturn"
$expPlan = Read-Expected $exp722 @("Spending Review Group", "Plan Source Code") "plan"

# --- Excel ---------------------------------------------------------------------------------------------------------
$preExisting = @(Get-Process EXCEL -ErrorAction SilentlyContinue | ForEach-Object { $_.Id })
$xl = New-Object -ComObject Excel.Application
$xlPid = @(Get-Process EXCEL -ErrorAction SilentlyContinue | Where-Object { $preExisting -notcontains $_.Id } | ForEach-Object { $_.Id }) | Select-Object -First 1
$xl.Visible = $true
$xl.DisplayAlerts = $false
$wb = $null
$ribbonHidden = $false
$tmpWorkbook = ""
$allRows = New-Object System.Collections.ArrayList
$summary = @()
try {
    $wb = $xl.Workbooks.Add()
    $connString = "OLEDB;Provider=MSOLAP;Data Source=$server;Initial Catalog=$database;Integrated Security=SSPI;Persist Security Info=False"

    function Add-Pivot($ws, [string]$connName, [string]$ptName, [int]$topRow, [string[]]$rowFields, [string]$measure, [string]$measureTitle) {
        # a connection to the cube of the open model (a Power BI model is the cube named Model), a cache, a PivotTable
        $conn = $wb.Connections.Add2($connName, "Open model", $connString, "Model", 1, $false, $false)
        $cache = $wb.PivotCaches().Create(2, $conn)
        $pt = $cache.CreatePivotTable("'" + $ws.Name + "'!R" + $topRow + "C1", $ptName)
        $pt.ManualUpdate = $true
        try {
            $m = $pt.CubeFields.Item($measure)
            $m.Orientation = 4
            $col = $pt.CubeFields.Item("[Fiscal Year].[Financial Year]")
            $col.Orientation = 2
            $pos = 1
            foreach ($f in $rowFields) {
                $cf = $pt.CubeFields.Item($f)
                $cf.Orientation = 1
                $cf.Position = $pos
                $pos++
            }
        }
        finally { $pt.ManualUpdate = $false }
        $pt.RowAxisLayout(1)          # tabular
        $pt.RepeatAllLabels(2)        # every row carries its own labels
        $pt.ColumnGrand = $false
        $pt.RowGrand = $false
        $pt.TableStyle2 = "PivotStyleMedium2"
        foreach ($pf in $pt.PivotFields()) {
            try { if ($pf.Orientation -eq 1) { $pf.Subtotals(1) = $false } } catch { }
        }
        $pt.ShowDrillIndicators = $false
        $pt.TableRange1.Columns.AutoFit() | Out-Null
        return $pt
    }

    function Read-Pivot($ws, $pt, [int]$rowFieldCount, [int]$keyCount) {
        # returns a hashtable key -> double, and the cell count; the key is the row labels and the year, joined by |
        $body = $pt.DataBodyRange
        $first = $body.Row; $last = $first + $body.Rows.Count - 1
        $firstCol = $body.Column; $lastCol = $firstCol + $body.Columns.Count - 1
        $vals = $body.Value2
        $labels = $ws.Range($ws.Cells($first, $firstCol - $rowFieldCount), $ws.Cells($last, $firstCol - 1)).Value2
        $years = $ws.Range($ws.Cells($first - 1, $firstCol), $ws.Cells($first - 1, $lastCol)).Value2
        $map = @{}
        $n = $body.Rows.Count
        for ($i = 1; $i -le $n; $i++) {
            $parts = @()
            for ($k = 1; $k -le $rowFieldCount; $k++) { $parts += (Get-Norm $labels[$i, $k]) }
            for ($j = 1; $j -le $body.Columns.Count; $j++) {
                $v = $vals[$i, $j]
                if ($null -ne $v -and $v -is [double]) {
                    $map[((($parts | Select-Object -First $keyCount) -join "|") + "|" + (Get-Norm $years[1, $j]))] = [decimal]$v
                }
            }
        }
        return $map
    }

    function Compare-Cells([string]$sheet, $got, $want) {
        $keys = @($got.Keys) + @($want.Keys) | Sort-Object -Unique
        $equal = 0; $diff = 0; $onlyPivot = 0; $onlyExpected = 0
        foreach ($k in $keys) {
            $g = $got[$k]; $w = $want[$k]
            $d = $null; $status = ""
            if ($null -ne $g -and $null -ne $w) {
                $d = [math]::Round($g - $w, 4)
                if ([math]::Abs($g - $w) -lt 0.00005) { $status = "equal"; $equal++ } else { $status = "different"; $diff++ }
            }
            elseif ($null -ne $g) { $status = "only in the pivot"; $onlyPivot++ }
            else { $status = "only in the expected values"; $onlyExpected++ }
            [void]$allRows.Add([pscustomobject]@{
                sheet = $sheet; cell = $k
                pivot = $(if ($null -ne $g) { $g.ToString("0.0000", [Globalization.CultureInfo]::InvariantCulture) } else { "" })
                expected = $(if ($null -ne $w) { $w.ToString("0.0000", [Globalization.CultureInfo]::InvariantCulture) } else { "" })
                difference = $(if ($null -ne $d) { $d.ToString("0.0000", [Globalization.CultureInfo]::InvariantCulture) } else { "" })
                status = $status
            })
        }
        return [pscustomobject]@{ sheet = $sheet; pivot_cells = $got.Count; expected_cells = $want.Count; equal = $equal; different = $diff; only_pivot = $onlyPivot; only_expected = $onlyExpected }
    }

    # sheet 1: outturn
    $ws1 = $wb.Worksheets.Item(1); $ws1.Name = "Outturn"
    $ws1.Range("A1").Value2 = "Outturn by department of the current structure and financial year, GBP thousand (spending positive, income negative)"
    $ws1.Range("A2").Value2 = "An Excel PivotTable over the open model, measure [Outturn]. Each cell equals DAX test 720 (SQL over dw.fact_outturn)."
    $ws1.Range("A1").Font.Bold = $true
    $pt1 = Add-Pivot $ws1 "Model Outturn" "OutturnByDepartment" 4 @("[Department (current structure)].[Department Number]", "[Department (current structure)].[Department]") "[Measures].[Outturn]" "Outturn"
    $got1 = Read-Pivot $ws1 $pt1 2 1
    $summary += Compare-Cells "Outturn" $got1 $expOutturn

    # sheet 2: plan
    $ws2 = $wb.Worksheets.Add([Type]::Missing, $wb.Worksheets.Item($wb.Worksheets.Count)); $ws2.Name = "Plan"
    $ws2.Range("A1").Value2 = "Plan by Spending Review group, plan source and financial year, GBP thousand"
    $ws2.Range("A2").Value2 = "An Excel PivotTable over the open model, measure [Plan]. Each cell equals DAX test 722 (SQL over dw.fact_plan)."
    $ws2.Range("A1").Font.Bold = $true
    $pt2 = Add-Pivot $ws2 "Model Plan" "PlanByGroup" 4 @("[Spending Review Group].[Spending Review Group]", "[Plan Source].[Plan Source Code]") "[Measures].[Plan]" "Plan"
    $got2 = Read-Pivot $ws2 $pt2 2 2
    $summary += Compare-Cells "Plan" $got2 $expPlan

    $summary | Format-Table -AutoSize | Out-String -Width 200 | Write-Host
    $bad = @($summary | Where-Object { $_.different -gt 0 -or $_.only_pivot -gt 0 -or $_.only_expected -gt 0 -or $_.equal -eq 0 }).Count

    if ($CellsCsv) {
        $dir = Split-Path -Parent $CellsCsv
        if ($dir) { New-Item -ItemType Directory -Force $dir | Out-Null }
        $lines = @($allRows | ConvertTo-Csv -NoTypeInformation)
        [IO.File]::WriteAllText($CellsCsv, (($lines -join "`n") + "`n"), (New-Object Text.UTF8Encoding($false)))   # UTF-8 without a byte order mark, LF line ends
        Write-Host "wrote $(Split-Path -Leaf $CellsCsv) ($($allRows.Count) cells)"
    }

    # the screenshot: the grid of the Outturn sheet, without the title bar (which holds the file name) and the ribbon.
    # PrintWindow draws the window from its own buffer, so it does not matter what lies on top of it.
    if ($Screenshot) {
        Add-Type -AssemblyName System.Drawing
        Add-Type -Namespace Win32 -Name Native -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool GetWindowRect(System.IntPtr h, out RECT r);
[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern bool PrintWindow(System.IntPtr h, System.IntPtr dc, uint flags);
public struct RECT { public int L, T, R, B; }
'@
        [void][Win32.Native]::SetProcessDPIAware()
        $ws1.Activate()
        $xl.WindowState = -4137     # maximised
        $xl.ExecuteExcel4Macro('SHOW.TOOLBAR("Ribbon",False)') | Out-Null
        $ribbonHidden = $true
        $xl.DisplayFormulaBar = $false
        $xl.ActiveWindow.DisplayGridlines = $false
        $xl.ActiveWindow.Zoom = $Zoom
        $xl.ActiveWindow.ScrollRow = 1; $xl.ActiveWindow.ScrollColumn = 1
        $ws1.Range("A3").Select() | Out-Null
        Start-Sleep -Seconds 3
        $hwnd = [IntPtr]$xl.Hwnd
        $rect = New-Object Win32.Native+RECT
        [void][Win32.Native]::GetWindowRect($hwnd, [ref]$rect)
        $ww = $rect.R - $rect.L; $wh = $rect.B - $rect.T
        $full = New-Object System.Drawing.Bitmap $ww, $wh
        $g = [System.Drawing.Graphics]::FromImage($full)
        $dc = $g.GetHdc()
        $ok = [Win32.Native]::PrintWindow($hwnd, $dc, 2)
        $g.ReleaseHdc($dc); $g.Dispose()
        if (-not $ok) { throw "PrintWindow failed" }
        if ($full.Width -lt ($CropX + $CropWidth) -or $full.Height -lt ($CropY + $CropHeight)) { throw "the window is $($full.Width) x $($full.Height), smaller than the crop" }
        $cropRect = New-Object System.Drawing.Rectangle $CropX, $CropY, $CropWidth, $CropHeight
        $bmp = $full.Clone($cropRect, $full.PixelFormat)
        $full.Dispose()
        $sd = Split-Path -Parent $Screenshot
        if ($sd) { New-Item -ItemType Directory -Force $sd | Out-Null }
        $bmp.Save($Screenshot, [System.Drawing.Imaging.ImageFormat]::Png)
        Write-Host ("wrote screenshot ({0} x {1}, window {2} x {3})" -f $bmp.Width, $bmp.Height, $ww, $wh)
        $bmp.Dispose()
        $xl.ExecuteExcel4Macro('SHOW.TOOLBAR("Ribbon",True)') | Out-Null
        $ribbonHidden = $false
        $xl.DisplayFormulaBar = $true
    }

    if ($Workbook) { $target = $Workbook } else { $tmpWorkbook = Join-Path ([IO.Path]::GetTempPath()) ("ukfr_pivot_" + [guid]::NewGuid().ToString("N") + ".xlsx"); $target = $tmpWorkbook }
    $wb.RemoveDocumentInformation(99)   # xlRDIAll: comments, document properties, personal information
    $wb.SaveAs($target, 51)
    Write-Host "saved a workbook of $((Get-Item $target).Length) bytes"
    if ($bad -gt 0) { Write-Host "FAILED: the pivot cells do not all equal the expected values"; $script:exitCode = 1 }
}
finally {
    if ($ribbonHidden) { try { $xl.ExecuteExcel4Macro('SHOW.TOOLBAR("Ribbon",True)') | Out-Null } catch { } }   # the ribbon setting belongs to the user, not to this run
    if (-not $KeepOpen) {
        if ($wb) { try { $wb.Close($false) } catch { } }
        try { $xl.Quit() } catch { }
        if ($xlPid) { Start-Sleep -Seconds 2; if (Get-Process -Id $xlPid -ErrorAction SilentlyContinue) { Stop-Process -Id $xlPid -Force } }
    }
    try { [void][Runtime.InteropServices.Marshal]::ReleaseComObject($xl) } catch { }
    if ($tmpWorkbook -and (Test-Path $tmpWorkbook)) { Remove-Item $tmpWorkbook -Force }
}
if ($script:exitCode) { exit $script:exitCode }
