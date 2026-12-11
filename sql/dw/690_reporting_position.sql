-- The reporting position: the year and period the executive summary reports on, as of each release. The model reads the
-- flags of the latest release through dw.v_model_fiscal_year and dw.v_model_fiscal_period, so the page moves to the next
-- year and period when a new release is loaded, with no change to the report. The file runs after the plan tables
-- because the model's year list includes a plan year outside the calendar (2017-18).
--   dw.v_financial_year_list    one row per financial year the model knows: the years of dw.dim_period, plus a plan
--                               year outside it. The one list of years: the views below and dw.v_model_fiscal_year read it
--   dw.v_reporting_position     one row per release
--     current_year        the year the release reports on
--     latest_period       the release's highest period: 3, 6, 9 or 12
--     last_full_year      the year of the newest year-end release that came out no later than this release
--                         (release_seq orders the releases): the current year after a year-end release, else usually
--                         the year before. A year-end release that came out after this one does not count. NULL for
--                         the first release, March 2019, which no year-end release precedes
--     is_year_end         1 when latest_period = 12: the current year is closed and the next year has no release yet,
--                         so there is no year to date
--   dw.v_reporting_year_flag    one row per release and year of dw.v_financial_year_list
--     is_current_year     the release's current_year
--     is_last_full_year   the release's last_full_year
--     is_closed_year      every year up to and including last_full_year
--   dw.v_reporting_period_flag  one row per release and period of dw.dim_period
--     is_latest_period    the release's own period: latest_period of current_year
--     is_year_to_date     periods 0 to latest_period of current_year; no period after a year-end release

DROP VIEW IF EXISTS dw.v_reporting_period_flag;
DROP VIEW IF EXISTS dw.v_reporting_year_flag;
DROP VIEW IF EXISTS dw.v_reporting_position;
DROP VIEW IF EXISTS dw.v_financial_year_list;
GO

CREATE VIEW dw.v_financial_year_list
AS
SELECT financial_year, fiscal_year_start
FROM dw.dim_period
GROUP BY financial_year, fiscal_year_start
UNION
SELECT DISTINCT p.financial_year, CAST(LEFT(p.financial_year, 4) AS smallint)
FROM dw.fact_plan AS p
WHERE NOT EXISTS (SELECT 1 FROM dw.dim_period AS d WHERE d.financial_year = p.financial_year);
GO

CREATE VIEW dw.v_reporting_position
AS
SELECT r.release_key,
       r.is_latest_release,
       r.financial_year AS current_year,
       y.fiscal_year_start AS current_year_start,
       r.highest_period AS latest_period,
       full_year.financial_year AS last_full_year,
       full_year.fiscal_year_start AS last_full_year_start,
       CAST(CASE WHEN r.highest_period = 12 THEN 1 ELSE 0 END AS bit) AS is_year_end
FROM dw.dim_release AS r
JOIN dw.v_financial_year_list AS y ON y.financial_year = r.financial_year
OUTER APPLY (
    -- the newest year-end release that came out no later than this release (itself, when it is one)
    SELECT TOP (1) e.financial_year, ey.fiscal_year_start
    FROM dw.dim_release AS e
    JOIN dw.v_financial_year_list AS ey ON ey.financial_year = e.financial_year
    WHERE e.is_year_end_release = 1 AND e.release_seq <= r.release_seq
    ORDER BY e.release_seq DESC
) AS full_year;
GO

CREATE VIEW dw.v_reporting_year_flag
AS
SELECT p.release_key,
       y.financial_year,
       CAST(CASE WHEN y.financial_year = p.current_year THEN 1 ELSE 0 END AS bit) AS is_current_year,
       CAST(CASE WHEN y.financial_year = p.last_full_year THEN 1 ELSE 0 END AS bit) AS is_last_full_year,
       CAST(CASE WHEN y.fiscal_year_start <= p.last_full_year_start THEN 1 ELSE 0 END AS bit) AS is_closed_year
FROM dw.v_reporting_position AS p
CROSS JOIN dw.v_financial_year_list AS y;
GO

CREATE VIEW dw.v_reporting_period_flag
AS
SELECT p.release_key,
       d.period_key,
       CAST(CASE WHEN d.financial_year = p.current_year AND d.period = p.latest_period THEN 1 ELSE 0 END AS bit)
           AS is_latest_period,
       CAST(CASE WHEN p.is_year_end = 0 AND d.financial_year = p.current_year AND d.period <= p.latest_period
                 THEN 1 ELSE 0 END AS bit) AS is_year_to_date
FROM dw.v_reporting_position AS p
CROSS JOIN dw.dim_period AS d;
GO
