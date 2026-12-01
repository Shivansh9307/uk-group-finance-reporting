-- test: for every release, financial year and control budget the total of scale.fact_outturn is exactly N times the total of dw.fact_outturn (decimal, no float), with N times the rows, N being the factor audit.scale_build records (so a replica that never loaded fails), and the grand total and the total of each financial year tie the same way
-- requires: scale.fact_outturn, audit.scale_build
WITH n AS (SELECT CAST(factor AS bigint) AS replicas FROM audit.scale_build),
rw AS (
    SELECT f.release_key, r.financial_year, f.control_budget_key, COUNT_BIG(*) AS n_rows, SUM(f.amount_delta) AS amount
    FROM dw.fact_outturn AS f JOIN dw.dim_release AS r ON r.release_key = f.release_key
    GROUP BY f.release_key, r.financial_year, f.control_budget_key
), scaled AS (
    SELECT f.release_key, r.financial_year, f.control_budget_key, COUNT_BIG(*) AS n_rows, SUM(f.amount_delta) AS amount
    FROM scale.fact_outturn AS f JOIN dw.dim_release AS r ON r.release_key = f.release_key
    GROUP BY f.release_key, r.financial_year, f.control_budget_key
)
SELECT 'release x year x control budget: the scale total is not N times the real total' AS problem,
       CONCAT('release ', COALESCE(s.release_key, x.release_key), ', ', COALESCE(s.financial_year, x.financial_year), ', control budget ',
              COALESCE(s.control_budget_key, x.control_budget_key), ': scale ', s.amount, ' (', s.n_rows, ' rows), real ', x.amount, ' (', x.n_rows, ' rows)') AS detail
FROM scaled AS s
FULL OUTER JOIN rw AS x ON x.release_key = s.release_key AND x.control_budget_key = s.control_budget_key
CROSS JOIN n
WHERE s.release_key IS NULL OR x.release_key IS NULL OR s.amount <> n.replicas * x.amount OR s.n_rows <> n.replicas * x.n_rows
UNION ALL
SELECT 'financial year: the scale total is not N times the real total', CONCAT(COALESCE(s.financial_year, x.financial_year), ': scale ', s.amount, ', real ', x.amount)
FROM (SELECT financial_year, SUM(amount) AS amount FROM scaled GROUP BY financial_year) AS s
FULL OUTER JOIN (SELECT financial_year, SUM(amount) AS amount FROM rw GROUP BY financial_year) AS x ON x.financial_year = s.financial_year
CROSS JOIN n
WHERE s.financial_year IS NULL OR x.financial_year IS NULL OR s.amount <> n.replicas * x.amount
UNION ALL
SELECT 'grand total: the scale total is not N times the real total', CONCAT('scale ', s.amount, ', real ', x.amount, ', N ', n.replicas)
FROM (SELECT SUM(amount) AS amount FROM scaled) AS s CROSS JOIN (SELECT SUM(amount) AS amount FROM rw) AS x CROSS JOIN n
WHERE s.amount <> n.replicas * x.amount;
