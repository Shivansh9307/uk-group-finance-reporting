// as_monthly_partitions.csx
//
// Writes the monthly partitions of 'Fact Outturn' in the Analysis Services side-car model (model_as/). One Import
// partition per fiscal month, each with its own query:
//
//     SELECT <columns> FROM dw.v_as_fact_outturn WHERE period_key = <yyyypp>
//
// A partition is named P<yyyypp>. The list of months comes from the environment variable UKFR_AS_PERIODS (comma-separated
// period keys), which tools\deploy_as.ps1 fills from the months the side-car fact holds, so that no month without rows
// gets a partition. Existing partitions of the table are replaced. Running it twice gives no second change.
//
// This is partitioning in Analysis Services. It is not Power BI incremental refresh: there is no refresh policy, no
// range parameters, and nothing here needs the Power BI service.
//
// Run (from the repository root; the periods come from the side-car database):
//   powershell.exe -NoProfile -File tools\deploy_as.ps1 -Action Generate -MaxPeriod 202602
// or by hand, with the variable set:
//   $env:UKFR_AS_PERIODS = '201811,201812,201901'
//   powershell.exe -NoProfile -File tools\run_te_script.ps1 -Script te\scripts\as_monthly_partitions.csx -Definition model_as\definition

const string TableName = "Fact Outturn";
const string SourceName = "SideCarSql";
const string Columns = "release_key, current_department_key, account_key, period_key, amount_delta, revision_no";
const string View = "dw.v_as_fact_outturn";

var raw = Environment.GetEnvironmentVariable("UKFR_AS_PERIODS");
if (string.IsNullOrWhiteSpace(raw))
{
    Error("UKFR_AS_PERIODS is not set: give the period keys (yyyypp, comma-separated) the fact holds.");
    return;
}

var keys = new List<int>();
foreach (var part in raw.Split(new[] { ',', ';', ' ' }, StringSplitOptions.RemoveEmptyEntries))
{
    int key;
    if (!int.TryParse(part, out key) || key / 100 < 2000 || key / 100 > 2100 || key % 100 > 12)
    {
        Error("Not a period key (yyyypp, pp 00 to 12): " + part);
        return;
    }
    if (!keys.Contains(key)) keys.Add(key);
}
keys.Sort();

if (!Model.Tables.Contains(TableName)) { Error("Table not found: " + TableName); return; }
var table = Model.Tables[TableName];
var dataSource = Model.DataSources[SourceName];

// A table cannot be left with no partition, so the old ones are renamed, the new ones added, and the old ones deleted last.
var olds = table.Partitions.ToList();
foreach (var old in olds) old.Name = "replaced_" + old.Name;

foreach (var key in keys)
{
    var p = table.AddPartition("P" + key, "SELECT " + Columns + " FROM " + View + " WHERE period_key = " + key);
    p.Mode = ModeType.Import;
    p.DataSource = dataSource;
}

foreach (var old in olds) old.Delete();

Info("Partitions of " + TableName + ": " + table.Partitions.Count + " (P" + keys[0] + " to P" + keys[keys.Count - 1] + ")");
