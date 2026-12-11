-- Expected rows for tests/dax/778_exec_reporting_position.dax, from the release and period tables by a second route:
-- the last full year is the year of the newest year-end release (not "the current year or the one before"), and the
-- years are the calendar's plus a plan year outside it.
WITH latest AS (
    SELECT financial_year, highest_period FROM dw.dim_release WHERE is_latest_release = 1
), full_year AS (
    SELECT TOP (1) financial_year FROM dw.dim_release WHERE is_year_end_release = 1 ORDER BY release_seq DESC
), years AS (
    SELECT DISTINCT financial_year, CAST(LEFT(financial_year, 4) AS int) AS start_year FROM dw.dim_period
    UNION
    SELECT DISTINCT financial_year, CAST(LEFT(financial_year, 4) AS int) FROM dw.fact_plan
)
SELECT 'current_year' AS flag, financial_year AS member FROM latest
UNION ALL
SELECT 'last_full_year', financial_year FROM full_year
UNION ALL
SELECT 'closed_year', y.financial_year FROM years AS y
WHERE y.start_year <= (SELECT CAST(LEFT(financial_year, 4) AS int) FROM full_year)
UNION ALL
SELECT 'latest_period', p.financial_year + ' ' + p.period_label
FROM dw.dim_period AS p JOIN latest AS l ON l.financial_year = p.financial_year AND l.highest_period = p.period
UNION ALL
SELECT 'year_to_date', p.financial_year + ' ' + p.period_label
FROM dw.dim_period AS p JOIN latest AS l ON l.financial_year = p.financial_year
WHERE p.period <= l.highest_period AND l.highest_period < 12
ORDER BY flag, member;
