-- test: the model's reporting position flags exactly one latest release, one current year, one last full year and one latest period; the last full year equals the latest year-end release found by a second route, the year to date is periods 0 to the latest period of the current year (none after a year-end release), and the same holds as of every earlier release
WITH latest AS (
    SELECT release_key, financial_year, highest_period FROM dw.dim_release WHERE is_latest_release = 1
), full_year_by_release AS (
    -- second route: the newest year-end release published up to and including each release
    SELECT r.release_key,
           (SELECT TOP (1) e.financial_year FROM dw.dim_release AS e
            WHERE e.is_year_end_release = 1 AND e.release_seq <= r.release_seq
            ORDER BY e.release_seq DESC) AS full_year
    FROM dw.dim_release AS r
)
SELECT 'latest releases flagged' AS problem, CAST(COUNT(*) AS varchar(20)) AS detail
FROM dw.dim_release WHERE is_latest_release = 1 HAVING COUNT(*) <> 1
UNION ALL
SELECT 'current years flagged in dw.v_model_fiscal_year', CAST(COUNT(*) AS varchar(20))
FROM dw.v_model_fiscal_year WHERE is_current_year = 1 HAVING COUNT(*) <> 1
UNION ALL
SELECT 'last full years flagged in dw.v_model_fiscal_year', CAST(COUNT(*) AS varchar(20))
FROM dw.v_model_fiscal_year WHERE is_last_full_year = 1 HAVING COUNT(*) <> 1
UNION ALL
SELECT 'latest periods flagged in dw.v_model_fiscal_period', CAST(COUNT(*) AS varchar(20))
FROM dw.v_model_fiscal_period WHERE is_latest_period = 1 HAVING COUNT(*) <> 1
UNION ALL
SELECT 'the current year is not the latest release''s year', y.financial_year
FROM dw.v_model_fiscal_year AS y CROSS JOIN latest AS l
WHERE y.is_current_year = 1 AND y.financial_year <> l.financial_year
UNION ALL
SELECT 'the last full year is not the newest year-end release''s year', y.financial_year
FROM dw.v_model_fiscal_year AS y
JOIN full_year_by_release AS f ON f.release_key = (SELECT release_key FROM latest)
WHERE y.is_last_full_year = 1 AND (f.full_year IS NULL OR y.financial_year <> f.full_year)
UNION ALL
SELECT 'the latest period is not the latest release''s highest period', p.period_label
FROM dw.v_model_fiscal_period AS p CROSS JOIN latest AS l
WHERE p.is_latest_period = 1 AND (p.financial_year <> l.financial_year OR p.period <> l.highest_period)
UNION ALL
SELECT 'a closed year is after the last full year, or a year up to it is not closed', y.financial_year
FROM dw.v_model_fiscal_year AS y
CROSS JOIN (SELECT fiscal_year_start FROM dw.v_model_fiscal_year WHERE is_last_full_year = 1) AS f
WHERE y.is_closed_year <> CASE WHEN y.fiscal_year_start <= f.fiscal_year_start THEN 1 ELSE 0 END
UNION ALL
SELECT 'the year to date of the model is not periods 0 to the latest period of the current year', d.period_label
FROM dw.dim_period AS d
JOIN dw.v_model_fiscal_period AS p ON p.period_key = d.period_key
CROSS JOIN latest AS l
WHERE p.is_year_to_date <> CASE WHEN l.highest_period < 12 AND d.financial_year = l.financial_year
                                 AND d.period <= l.highest_period THEN 1 ELSE 0 END
UNION ALL
SELECT 'as of a release: not one current year and one latest period, or a last full year that differs from the second route',
       CAST(p.release_key AS varchar(20))
FROM dw.v_reporting_position AS p
JOIN full_year_by_release AS f ON f.release_key = p.release_key
WHERE (SELECT COUNT(*) FROM dw.v_reporting_year_flag AS y WHERE y.release_key = p.release_key AND y.is_current_year = 1) <> 1
   OR (SELECT COUNT(*) FROM dw.v_reporting_period_flag AS q WHERE q.release_key = p.release_key AND q.is_latest_period = 1) <> 1
   OR (SELECT COUNT(*) FROM dw.v_reporting_year_flag AS y WHERE y.release_key = p.release_key AND y.is_last_full_year = 1)
      <> CASE WHEN f.full_year IS NULL THEN 0 ELSE 1 END
   OR COALESCE(p.last_full_year, '') <> COALESCE(f.full_year, '')
UNION ALL
SELECT 'a year-end release has a year to date', CAST(p.release_key AS varchar(20))
FROM dw.v_reporting_position AS p
WHERE p.is_year_end = 1
  AND EXISTS (SELECT 1 FROM dw.v_reporting_period_flag AS q WHERE q.release_key = p.release_key AND q.is_year_to_date = 1);
