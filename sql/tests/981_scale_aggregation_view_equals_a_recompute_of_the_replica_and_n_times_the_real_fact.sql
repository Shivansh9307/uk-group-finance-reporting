-- test: scale.v_model_fact_outturn_month_agg has one row for each distinct release, period, department and account of the replica (counted a second way, from the distinct keys), its row_count adds up to the rows of the replica and its amount to the replica total, every financial year of it equals the replica summed on dw.dim_period and N times the real fact summed the same way (N from audit.scale_build), every row has a period_start_date on the first of a month, the amount is decimal(19,4), and the view description begins SCALE REPLICA
-- requires: scale.fact_outturn, scale.v_model_fact_outturn_month_agg, audit.scale_build
WITH a AS (SELECT * FROM scale.v_model_fact_outturn_month_agg),
n AS (SELECT CAST(factor AS bigint) AS replicas FROM audit.scale_build),
distinct_keys AS (
    SELECT COUNT_BIG(*) AS n FROM (SELECT DISTINCT release_key, period_key, current_department_key, account_key FROM scale.fact_outturn) AS d
),
by_year_agg AS (
    SELECT p.financial_year, SUM(a.amount_delta) AS amount, SUM(a.row_count) AS n_rows
    FROM a JOIN dw.dim_period AS p ON p.period_key = a.period_key GROUP BY p.financial_year
),
by_year_replica AS (
    SELECT p.financial_year, SUM(f.amount_delta) AS amount, COUNT_BIG(*) AS n_rows
    FROM scale.fact_outturn AS f JOIN dw.dim_period AS p ON p.period_key = f.period_key GROUP BY p.financial_year
),
by_year_real AS (
    SELECT p.financial_year, SUM(f.amount_delta) AS amount, COUNT_BIG(*) AS n_rows
    FROM dw.fact_outturn AS f JOIN dw.dim_period AS p ON p.period_key = f.period_key GROUP BY p.financial_year
)
SELECT 'the number of aggregated rows is not the number of distinct release, period, department and account keys of the replica' AS problem,
       CONCAT((SELECT COUNT_BIG(*) FROM a), ' rows, ', k.n, ' distinct key combinations') AS detail
FROM distinct_keys AS k WHERE k.n <> (SELECT COUNT_BIG(*) FROM a)
UNION ALL
SELECT 'row_count does not add up to the rows of the replica, or the amount to its total',
       CONCAT('rows ', (SELECT SUM(row_count) FROM a), ' against ', (SELECT COUNT_BIG(*) FROM scale.fact_outturn),
              '; amount ', (SELECT SUM(amount_delta) FROM a), ' against ', (SELECT SUM(amount_delta) FROM scale.fact_outturn))
WHERE (SELECT SUM(row_count) FROM a) <> (SELECT COUNT_BIG(*) FROM scale.fact_outturn)
   OR (SELECT SUM(amount_delta) FROM a) <> (SELECT SUM(amount_delta) FROM scale.fact_outturn)
UNION ALL
SELECT 'a financial year of the aggregation is not the replica summed on dw.dim_period, or not N times the real fact',
       CONCAT(COALESCE(g.financial_year, r.financial_year, x.financial_year), ': aggregation ', g.amount, ' (', g.n_rows, ' rows), replica ', r.amount,
              ' (', r.n_rows, ' rows), real ', x.amount, ' (', x.n_rows, ' rows), N ', n.replicas)
FROM by_year_agg AS g
FULL OUTER JOIN by_year_replica AS r ON r.financial_year = g.financial_year
FULL OUTER JOIN by_year_real AS x ON x.financial_year = COALESCE(g.financial_year, r.financial_year)
CROSS JOIN n
WHERE g.financial_year IS NULL OR r.financial_year IS NULL OR x.financial_year IS NULL
   OR g.amount <> r.amount OR g.n_rows <> r.n_rows OR g.amount <> n.replicas * x.amount OR g.n_rows <> n.replicas * x.n_rows
UNION ALL
SELECT 'a row has no period_start_date or one that is not the first of a month', CONCAT('period ', period_key, ', date ', period_start_date)
FROM a WHERE period_start_date IS NULL OR DATEPART(day, period_start_date) <> 1
GROUP BY period_key, period_start_date
UNION ALL
SELECT 'the amount column of the aggregation is not decimal(19,4)', CONCAT(ty.name, '(', c.precision, ',', c.scale, ')')
FROM sys.columns AS c JOIN sys.types AS ty ON ty.user_type_id = c.user_type_id
WHERE c.object_id = OBJECT_ID('scale.v_model_fact_outturn_month_agg') AND c.name = 'amount_delta'
  AND NOT (ty.name = 'decimal' AND c.precision = 19 AND c.scale = 4)
UNION ALL
SELECT 'a float or real column in the aggregation view', c.name
FROM sys.columns AS c JOIN sys.types AS ty ON ty.user_type_id = c.user_type_id
WHERE c.object_id = OBJECT_ID('scale.v_model_fact_outturn_month_agg') AND ty.name IN ('float', 'real')
UNION ALL
SELECT 'the view description does not begin SCALE REPLICA', 'scale.v_model_fact_outturn_month_agg'
WHERE NOT EXISTS (SELECT 1 FROM sys.extended_properties AS e
                  WHERE e.class = 1 AND e.major_id = OBJECT_ID('scale.v_model_fact_outturn_month_agg') AND e.minor_id = 0 AND e.name = 'MS_Description'
                    AND CAST(e.value AS nvarchar(4000)) LIKE 'SCALE REPLICA%');
