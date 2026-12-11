-- The reporting position: the year and period the executive summary reports on, as of each release. The model reads the
-- flags of the latest release through dw.v_model_fiscal_year and dw.v_model_fiscal_period, so the page moves to the next
-- year and period when a new release is loaded, with no change to the report. The file runs after the plan tables
-- because the model's year list includes a plan year outside the calendar (2017-18).
--   dw.v_reporting_position     one row per release
--     current_year        the year the release reports on
--     latest_period       the release's highest period: 3, 6, 9 or 12
--     last_full_year      the latest year whose period 12 is out: the current year after a year-end release, else the
--                         year before if its year-end release is in the data (NULL for the first release, March 2019,
--                         whose year before has no release)
--     is_year_end         1 when latest_period = 12: the current year is closed and the next year has no release yet,
--                         so there is no year to date
--   dw.v_reporting_year_flag    one row per release and financial year of dw.v_model_fiscal_year
--     is_current_year     the release's current_year
--     is_last_full_year   the release's last_full_year
--     is_closed_year      every year up to and including last_full_year
--   dw.v_reporting_period_flag  one row per release and period of dw.dim_period
--     is_latest_period    the release's own period: latest_period of current_year
--     is_year_to_date     periods 0 to latest_period of current_year; no period after a year-end release

DROP VIEW IF EXISTS dw.v_reporting_period_flag;
DROP VIEW IF EXISTS dw.v_reporting_year_flag;
DROP VIEW IF EXISTS dw.v_reporting_position;
GO

CREATE VIEW dw.v_reporting_position
AS
WITH y AS (
    -- the years of dw.v_model_fiscal_year: the calendar's, plus a plan year outside it
    SELECT financial_year, fiscal_year_start FROM dw.dim_period GROUP BY financial_year, fiscal_year_start
    UNION
    SELECT DISTINCT p.financial_year, CAST(LEFT(p.financial_year, 4) AS smallint) FROM dw.fact_plan AS p
)
SELECT r.release_key,
       r.is_latest_release,
       r.financial_year AS current_year,
       y.fiscal_year_start AS current_year_start,
       r.highest_period AS latest_period,
       CASE WHEN r.highest_period = 12 THEN r.financial_year ELSE prior.financial_year END AS last_full_year,
       CASE WHEN r.highest_period = 12 THEN y.fiscal_year_start ELSE prior.fiscal_year_start END AS last_full_year_start,
       CAST(CASE WHEN r.highest_period = 12 THEN 1 ELSE 0 END AS bit) AS is_year_end
FROM dw.dim_release AS r
JOIN y ON y.financial_year = r.financial_year
LEFT JOIN y AS prior
       ON prior.fiscal_year_start = y.fiscal_year_start - 1
      AND EXISTS (SELECT 1 FROM dw.dim_release AS e WHERE e.financial_year = prior.financial_year AND e.is_year_end_release = 1);
GO

CREATE VIEW dw.v_reporting_year_flag
AS
WITH y AS (
    -- the years of dw.v_model_fiscal_year: the calendar's, plus a plan year outside it
    SELECT financial_year, fiscal_year_start FROM dw.dim_period GROUP BY financial_year, fiscal_year_start
    UNION
    SELECT DISTINCT p.financial_year, CAST(LEFT(p.financial_year, 4) AS smallint) FROM dw.fact_plan AS p
)
SELECT p.release_key,
       y.financial_year,
       CAST(CASE WHEN y.financial_year = p.current_year THEN 1 ELSE 0 END AS bit) AS is_current_year,
       CAST(CASE WHEN y.financial_year = p.last_full_year THEN 1 ELSE 0 END AS bit) AS is_last_full_year,
       CAST(CASE WHEN y.fiscal_year_start <= p.last_full_year_start THEN 1 ELSE 0 END AS bit) AS is_closed_year
FROM dw.v_reporting_position AS p
CROSS JOIN y;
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
