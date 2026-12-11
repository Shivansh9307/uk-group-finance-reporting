// display_folders.csx
//
// Applies the display-folder convention of the model: one folder per measure family, the folder
// "Derived" on every visible column of a table that is labelled derived, and the folder "Authored"
// on every visible column of the authored tables listed below (names and descriptions I wrote; no
// amount in them). The convention is in this file, nothing else decides a folder.
//
//   Base                          the plain outturn
//   Plan                          plan, outturn on the plan's basis, the comparison measure
//   Plan\Derived                  the phased plan (derived, never published)
//   Plan\Ranking                  ranks over the plan variance
//   Plan\Status                   the plan tolerance, the risk threshold and the plan status (favourable, on plan, adverse)
//   Statement                     the group income and expenditure statement
//   Statement\Windows             window, offset and rank measures of the statement
//   Restatement                   how a figure changed from release to release
//   Restatement\Excluding flagged rows
//   Current Structure             department structure as reported and as it is now
//   Real Terms                    every measure whose name ends in " (real terms)"
//   Report Labels                 text for page headers, panel titles, the headline sentence and chart alt text
//   Audit and control             the data-controls tables (file, plan coverage, annual, PSS and load controls)
//   TAC\Balance sheet, TAC\Income statement and cash flow, TAC\Cash flow, TAC\Elimination control
//                                 the NHS trust accounts: balance sheet and restatement, flows, derived cash flow, elimination gap
//
// A visible measure that is neither in the table nor a real-terms measure makes the script fail
// with the list of such measures, and so does a name in the table that is not a measure of the
// model. Hidden measures are left alone.
//
// Run (from the repository root):
//   powershell.exe -NoProfile -File tools\run_te_script.ps1 -Script te\scripts\display_folders.csx
// Running it twice gives no second change.

var folderOf = new Dictionary<string, string>
{
    { "Outturn", "Base" },
    { "Outturn (plan basis)", "Plan" },
    { "Comparison Amount", "Plan" },
    { "Plan", "Plan" },
    { "Plan Below Grain", "Plan" },
    { "Plan (phased)", @"Plan\Derived" },
    { "Department Group Rank (YTD Variance %)", @"Plan\Ranking" },
    { "Statement Amount", "Statement" },
    { "Statement Amount (plan basis)", "Statement" },
    { "Statement Variance", "Statement" },
    { "Statement Variance %", "Statement" },
    { "Statement Plan", "Statement" },
    { "Statement Amount PY (OFFSET)", @"Statement\Windows" },
    { "Statement Amount Running (WINDOW)", @"Statement\Windows" },
    { "Statement Amount Moving 3 Months (WINDOW)", @"Statement\Windows" },
    { "Department Rank (Statement Amount)", @"Statement\Windows" },
    { "Outturn as at Release", "Restatement" },
    { "Outturn as First Reported", "Restatement" },
    { "Revision since First Reported", "Restatement" },
    { "Revision %", "Restatement" },
    { "Revision in Release", "Restatement" },
    { "Restatement in Release", "Restatement" },
    { "Gross Revision in Release", "Restatement" },
    { "Gross Restatement in Release", "Restatement" },
    { "Gross Revision in Release (excl. flagged)", @"Restatement\Excluding flagged rows" },
    { "Gross Restatement in Release (excl. flagged)", @"Restatement\Excluding flagged rows" },
    { "Outturn (current structure)", "Current Structure" },
    { "Outturn (as reported structure)", "Current Structure" },
    { "Machinery of Government Transfer", "Current Structure" },
    { "Outturn (estimated mapping)", "Current Structure" },
    { "Estimated Mapping Share", "Current Structure" },
    { "Plan Source and Grain", "Plan" },
    { "Plan and Outturn by Scenario", "Plan" },
    { "Variance to Phased Plan", @"Plan\Derived" },
    { "Variance to Phased Plan %", @"Plan\Derived" },
    { "Latest Release in View", "Report Labels" },
    { "Plan Measure Label", "Report Labels" },
    { "Plan Tolerance", @"Plan\Status" },
    { "Underspend Risk Threshold", @"Plan\Status" },
    { "Plan Status", @"Plan\Status" },
    { "Plan Status Word", @"Plan\Status" },
    { "Phased Plan Status", @"Plan\Derived" },
    { "Phased Plan Status Word", @"Plan\Derived" },
    { "Full Year Message", "Report Labels" },
    { "Year to Date Message", "Report Labels" },
    { "Headline Message", "Report Labels" },
    { "Full Year Panel Title", "Report Labels" },
    { "Full Year Panel Subtitle", "Report Labels" },
    { "Year to Date Panel Title", "Report Labels" },
    { "Year to Date Panel Subtitle", "Report Labels" },
    { "Outturn Panel Title", "Report Labels" },
    { "Department Chart Title", "Report Labels" },
    { "Trend Chart Alt Text", "Report Labels" },
    { "Department Chart Alt Text", "Report Labels" },
    { "Trend Chart Title", "Report Labels" },
    { "Price Base Year", "Real Terms" },
    { "Year to Date Variance Alt Text", "Report Labels" },
    { "Year to Date Status Alt Text", "Report Labels" },
    { "Year to Date Variance % Alt Text", "Report Labels" },
    { "Year to Date Phased Plan Alt Text", "Report Labels" },
    { "Year to Date Outturn Alt Text", "Report Labels" },
    { "File Total (4 decimals)", "Audit and control" },
    { "Outturn as at Release (own year)", "Audit and control" },
    { "Difference to File Total", "Audit and control" },
    { "Plan Coverage Total", "Audit and control" },
    { "Rows Read", "Audit and control" },
    { "Rows Loaded", "Audit and control" },
    { "Rows Quarantined", "Audit and control" },
    { "Web Rows Quarantined", "Audit and control" },
    { "TAC Closing Balance", @"TAC\Balance sheet" },
    { "TAC Opening Balance", @"TAC\Balance sheet" },
    { "TAC Prior Year Closing Balance", @"TAC\Balance sheet" },
    { "TAC Opening less Prior Year Closing", @"TAC\Balance sheet" },
    { "TAC Restatement", @"TAC\Balance sheet" },
    { "TAC Amount", @"TAC\Income statement and cash flow" },
    { "TAC Providers Reporting", @"TAC\Balance sheet" },
    { "TAC Cash Flow (published)", @"TAC\Cash flow" },
    { "TAC Provider Sum (control)", @"TAC\Elimination control" },
    { "TAC Cash Flow (derived)", @"TAC\Cash flow" },
    { "TAC Cash Flow Residual", @"TAC\Cash flow" },
    { "TAC Consolidated Total", @"TAC\Elimination control" },
    { "TAC Elimination Gap", @"TAC\Elimination control" },
    { "TAC Elimination Gap %", @"TAC\Elimination control" },
    { "TAC Net Change in Cash (published)", @"TAC\Cash flow" },
    { "TAC Cash Movement (balance sheet)", @"TAC\Cash flow" },
    { "Pay Bridge Prior Paybill", "Pay bridge" },
    { "Pay Bridge Current Paybill", "Pay bridge" },
    { "Pay Bridge Volume", "Pay bridge" },
    { "Pay Bridge Rate", "Pay bridge" },
    { "Pay Bridge Mix", "Pay bridge" },
    { "Pay Bridge Entry and Exit", "Pay bridge" },
    { "Pay Bridge Change", "Pay bridge" },
    { "Pay Bridge Tie Difference", "Pay bridge" },
    { "Pay Bridge Rows Not Bridged", "Pay bridge" },
    { "Pay Bridge Step Amount", "Pay bridge" },
    { "Pay Paybill", @"Pay bridge\Trend" },
    { "Pay FTE", @"Pay bridge\Trend" },
    { "Pay Average Cost", @"Pay bridge\Trend" },
    { "Pay FTE Coverage", @"Pay bridge\Coverage" },
    { "Pay Paybill Coverage", @"Pay bridge\Coverage" },
    { "Pay Paybill Published", @"Pay bridge\Coverage" },
    { "Pay Paybill Mapped", @"Pay bridge\Coverage" },
    { "Pay Coverage Months", @"Pay bridge\Coverage" },
    { "Forecast Abs Error", "Forecast accuracy" },
    { "Forecast Abs Error (excl. flagged returns)", "Forecast accuracy" },
    { "Forecast Abs Outturn", "Forecast accuracy" },
    { "Forecast Abs Outturn (excl. flagged returns)", "Forecast accuracy" },
    { "Forecast Error", "Forecast accuracy" },
    { "Forecast Error (excl. flagged returns)", "Forecast accuracy" },
    { "Forecast WAPE", "Forecast accuracy" },
    { "Forecast WAPE (excl. flagged returns)", "Forecast accuracy" },
    { "Forecast Bias", "Forecast accuracy" },
    { "Forecast Bias (excl. flagged returns)", "Forecast accuracy" },
    { "Forecast Month WAPE", "Forecast accuracy" },
    { "Forecast Month WAPE (excl. flagged returns)", "Forecast accuracy" },
    { "Forecast Month Bias", "Forecast accuracy" },
    { "Forecast Month Bias (excl. flagged returns)", "Forecast accuracy" },
    { "Forecast MAPE", "Forecast accuracy" },
    { "Forecast MAPE (excl. flagged returns)", "Forecast accuracy" },
    { "Forecast Cells", "Forecast accuracy" },
    { "Forecast Cells (excl. flagged returns)", "Forecast accuracy" },
    { "Flagged Return Cells", "Forecast accuracy" },
    { "FTE x Cost Cell Coverage", "Forecast accuracy" },
    { "FTE x Cost Pay Cover", "Forecast accuracy" },
    { "Allocation Pool", "Allocation" },
    { "Allocated Amount", "Allocation" },
    { "Allocation Weight", "Allocation" },
    { "Allocation Rounding Adjustment", "Allocation" },
    { "Allocation Gap to Pool", "Allocation" },
    { "Allocation Average FTE", "Allocation" },
    { "Allocation Paybill (annualised)", "Allocation" },
    { "Departments Allocated To", "Allocation" },
    { "Departments Taking Part", "Allocation" },
    { "Departments Left Out (too few months)", "Allocation" },
    { "Left Out Weight Share", "Allocation" },
    { "Departments Without Workforce Data", "Allocation" },
    { "What-if Setting Key", "What-if (synthetic)" },
    { "What-if Pay Award", "What-if (synthetic)" },
    { "What-if Headcount Change", "What-if (synthetic)" },
    { "What-if Allocated Amount", "What-if (synthetic)" },
    { "What-if Effect on Allocated Amount", "What-if (synthetic)" },
    { "What-if Paybill", "What-if (synthetic)" },
    { "What-if Effect on Paybill", "What-if (synthetic)" }
};
const string RealTermsSuffix = " (real terms)";
const string RealTermsFolder = "Real Terms";
const string DerivedSuffix = "(derived)";
const string DerivedFolder = "Derived";
// Authored dimension tables (see the README register). Statement Measure, an authored field parameter, is
// labelled in its description only: its one visible column is what a slicer shows.
var authoredTables = new List<string> { "Scenario", "Spending Review Group", "Plan Source", "Plan Grain", "Statement Line", "TAC Cash Flow Line", "TAC Control Line", "TAC Consolidated Accounts", "Allocation Rule" };
const string AuthoredFolder = "Authored";

var problems = new List<string>();
var seen = new HashSet<string>();

foreach (var m in Model.AllMeasures)
{
    if (m.IsHidden) continue;
    string folder;
    if (m.Name.EndsWith(RealTermsSuffix)) folder = RealTermsFolder;
    else if (!folderOf.TryGetValue(m.Name, out folder))
    {
        problems.Add("no folder for measure " + m.Table.Name + "[" + m.Name + "]");
        continue;
    }
    seen.Add(m.Name);
    if (m.DisplayFolder != folder) m.DisplayFolder = folder;
}
foreach (var name in folderOf.Keys)
    if (!seen.Contains(name)) problems.Add("the convention names a measure that does not exist or is hidden: " + name);

foreach (var t in Model.Tables)
{
    if (!t.Name.EndsWith(DerivedSuffix)) continue;
    foreach (var c in t.Columns)
        if (!c.IsHidden && c.DisplayFolder != DerivedFolder) c.DisplayFolder = DerivedFolder;
}

foreach (var name in authoredTables)
{
    var t = Model.Tables.FirstOrDefault(x => x.Name == name);
    if (t == null) { problems.Add("the convention names an authored table that does not exist: " + name); continue; }
    foreach (var c in t.Columns)
        if (!c.IsHidden && c.DisplayFolder != AuthoredFolder) c.DisplayFolder = AuthoredFolder;
}

if (problems.Count > 0)
    throw new Exception(problems.Count + " problem(s):\n  " + string.Join("\n  ", problems));
Info("Display folders applied to " + seen.Count + " measures.");
