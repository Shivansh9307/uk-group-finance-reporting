-- scope: scale
-- scale.v_model_fact_outturn_month_agg: the aggregation table of the scale model, the SCALE REPLICA summed to month x
-- department x account x release.
--
-- Why this grain (docs/performance.md, the Scale section, has the numbers): these are the four dimensions a page of the
-- real report cuts outturn by (the month and so the financial year, the department of the current structure, the
-- economic category and so the statement line, and the release for a view as at a point in time). The other
-- dimensions of the fact (organisation, sub-segment, control budget, scenario) are left out, so a query by one of them
-- is a deliberate miss that goes to the DirectQuery table. period_key is one value per financial year and month (period
-- 0 holds what the source does not allocate to a month), so the grain is month, and the financial year follows from it.
--
-- period_start_date is the first day of the month; period 0 takes the first day of the financial year. It is a
-- function of period_key, so it does not change the grain. It is the column that the refresh policy's RangeStart and
-- RangeEnd filter (a datetime2, so that the comparison with the parameters is a datetime one in the source), and every row
-- has a value, so the filter drops no row.
-- amount_delta is cast back to decimal(19,4) so that the model column has the type of the detail column (a different
-- type makes the aggregation silently never hit). row_count is the number of detail rows the aggregated row stands for.
-- The 152 replicas collapse into one aggregated row of 152 times the amount, which is what the tie in the model tests checks.

DROP VIEW IF EXISTS scale.v_model_fact_outturn_month_agg;
GO
CREATE VIEW scale.v_model_fact_outturn_month_agg
AS
SELECT f.release_key, f.period_key, f.current_department_key, f.account_key,
       CAST(CASE WHEN p.month_start_date IS NULL THEN DATEFROMPARTS(p.fiscal_year_start, 4, 1) ELSE p.month_start_date END AS datetime2(0)) AS period_start_date,
       CAST(SUM(f.amount_delta) AS decimal(19,4)) AS amount_delta,
       COUNT_BIG(*) AS row_count
FROM scale.fact_outturn AS f
JOIN dw.dim_period AS p ON p.period_key = f.period_key
GROUP BY f.release_key, f.period_key, f.current_department_key, f.account_key, p.month_start_date, p.fiscal_year_start;
GO
EXEC sys.sp_addextendedproperty @name = N'MS_Description',
    @value = N'SCALE REPLICA, test rig, not data: the aggregation table of the scale model, scale.fact_outturn summed to month x department x account x release. Read only by the scale model.',
    @level0type = N'SCHEMA', @level0name = N'scale', @level1type = N'VIEW', @level1name = N'v_model_fact_outturn_month_agg';
GO
