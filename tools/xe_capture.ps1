<#
.SYNOPSIS
Captures the statements that reach SQL Server from a client, with an Extended Events session of its own.

.DESCRIPTION
-Action Start creates (replacing any session of the same name) and starts a session with a ring-buffer target that
records sql_batch_completed and rpc_completed for one database, with the client application name, the duration, the
row count and the statement text.
-Action Stop reads the ring buffer, writes one CSV row per statement, stops and DROPS the session. Nothing is left
behind on the server and no file is written on the server's disk.

Give each run a session name of its own (for example scale_agg_hit), so that two runs never touch each other's
sessions: Start replaces a session of the same name and Stop drops it. The CSV holds the statement text and no connection details: the host name, the login and the database are
left out on purpose, so the file can be committed after the text has been read.

Run with Windows PowerShell 5.1 (System.Data.SqlClient is a .NET Framework library), Windows authentication.

.PARAMETER Action
Start or Stop.

.PARAMETER Session
Session name, for example scale_agg_hit.

.PARAMETER Database
The database whose statements are kept. Default UKGroupFinance.

.PARAMETER Server
SQL Server instance. Default localhost.

.PARAMETER ExcludeClientApp
For Start: leave out the statements of clients with this application name. The capture is database-wide, so another
program using the same database during the run (a test run, say) would otherwise fill the file. Say so wherever the
capture is quoted. Default: nothing is left out.

.PARAMETER OutCsv
For Stop: the CSV to write.

.EXAMPLE
powershell.exe -NoProfile -File tools\xe_capture.ps1 -Action Start -Session scale_agg_hit
powershell.exe -NoProfile -File tools\xe_capture.ps1 -Action Stop -Session scale_agg_hit -OutCsv evidence\aggregations\xe_hit.csv
#>
param(
    [Parameter(Mandatory = $true)][ValidateSet("Start", "Stop")][string]$Action,
    [Parameter(Mandatory = $true)][string]$Session,
    [string]$Database = "UKGroupFinance",
    [string]$Server = "localhost",
    [string]$ExcludeClientApp = "",
    [string]$OutCsv = ""
)
$ErrorActionPreference = "Stop"
if ($PSVersionTable.PSEdition -eq "Core") { throw "Run this script with Windows PowerShell 5.1 (powershell.exe), not pwsh." }
if ($Session -notmatch '^[A-Za-z0-9_]+$') { throw "The session name may hold letters, digits and underscores only." }

$cs = "Server=$Server;Database=master;Integrated Security=SSPI;Encrypt=False;Application Name=xe_capture"
$cn = New-Object System.Data.SqlClient.SqlConnection($cs)
$cn.Open()
function Invoke-Sql([string]$text) {
    $cmd = $cn.CreateCommand()
    $cmd.CommandText = $text
    $cmd.CommandTimeout = 60
    $cmd.ExecuteNonQuery() | Out-Null
}
try {
    if ($Action -eq "Start") {
        $dbEsc = $Database.Replace("'", "''")
        $where = "sqlserver.database_name = N'$dbEsc'"
        if ($ExcludeClientApp) { $where += " AND sqlserver.client_app_name <> N'" + $ExcludeClientApp.Replace("'", "''") + "'" }
        Invoke-Sql "IF EXISTS (SELECT 1 FROM sys.server_event_sessions WHERE name = N'$Session') DROP EVENT SESSION [$Session] ON SERVER;"
        Invoke-Sql @"
CREATE EVENT SESSION [$Session] ON SERVER
ADD EVENT sqlserver.sql_batch_completed (
    SET collect_batch_text = 1
    ACTION (sqlserver.client_app_name)
    WHERE $where),
ADD EVENT sqlserver.rpc_completed (
    SET collect_statement = 1
    ACTION (sqlserver.client_app_name)
    WHERE $where)
ADD TARGET package0.ring_buffer (SET max_memory = 51200)
WITH (MAX_MEMORY = 51200 KB, EVENT_RETENTION_MODE = ALLOW_SINGLE_EVENT_LOSS, STARTUP_STATE = OFF);
"@
        Invoke-Sql "ALTER EVENT SESSION [$Session] ON SERVER STATE = START;"
        Write-Host "started $Session"
    }
    else {
        if (-not $OutCsv) { throw "-OutCsv is required for Stop." }
        $cmd = $cn.CreateCommand()
        $cmd.CommandText = "SELECT CAST(t.target_data AS nvarchar(max)) FROM sys.dm_xe_sessions AS s JOIN sys.dm_xe_session_targets AS t ON t.event_session_address = s.address WHERE s.name = @n AND t.target_name = N'ring_buffer'"
        [void]$cmd.Parameters.AddWithValue("@n", $Session)
        $xmlText = [string]$cmd.ExecuteScalar()
        $rows = @()
        if ($xmlText) {
            $doc = New-Object System.Xml.XmlDocument
            $doc.LoadXml($xmlText)
            foreach ($e in $doc.SelectNodes("//event")) {
                $get = { param($n) $node = $e.SelectSingleNode("data[@name='$n']/value"); if ($node) { $node.InnerText } else { "" } }
                $act = $e.SelectSingleNode("action[@name='client_app_name']/value")
                $text = if ($e.name -eq "rpc_completed") { & $get "statement" } else { & $get "batch_text" }
                $rows += [pscustomobject]@{
                    event       = $e.name
                    client_app  = if ($act) { $act.InnerText } else { "" }
                    duration_ms = [math]::Round(([double](& $get "duration")) / 1000.0, 1)
                    row_count   = & $get "row_count"
                    statement   = ($text -replace "\s+", " ").Trim()
                }
            }
        }
        $dir = Split-Path -Parent $OutCsv
        if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Force $dir | Out-Null }
        $utf8 = New-Object System.Text.UTF8Encoding($false)
        $lines = @("event,client_app,duration_ms,row_count,statement")
        foreach ($r in $rows) {
            $q = { param($v) '"' + ([string]$v).Replace('"', '""') + '"' }
            $lines += (@((& $q $r.event), (& $q $r.client_app), $r.duration_ms, $r.row_count, (& $q $r.statement)) -join ",")
        }
        [System.IO.File]::WriteAllText($OutCsv, (($lines -join "`n") + "`n"), $utf8)
        Write-Host ("wrote {0} statement(s) to {1}" -f $rows.Count, $OutCsv)
    }
}
finally {
    if ($Action -eq "Stop") {
        try { Invoke-Sql "IF EXISTS (SELECT 1 FROM sys.dm_xe_sessions WHERE name = N'$Session') ALTER EVENT SESSION [$Session] ON SERVER STATE = STOP;" } catch { }
        try { Invoke-Sql "IF EXISTS (SELECT 1 FROM sys.server_event_sessions WHERE name = N'$Session') DROP EVENT SESSION [$Session] ON SERVER;" } catch { }
    }
    $cn.Close()
}
