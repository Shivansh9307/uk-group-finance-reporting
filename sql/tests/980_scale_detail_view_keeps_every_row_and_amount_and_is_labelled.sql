-- test: scale.v_model_fact_outturn has as many rows and the same total as scale.fact_outturn, the same sums of every key, the replica columns agree with the table, the amount is decimal(19,4) like the real fact, no column is float, and the view's description begins SCALE REPLICA
-- requires: scale.fact_outturn, scale.v_model_fact_outturn
WITH t AS (
    SELECT COUNT_BIG(*) AS n, SUM(amount_delta) AS amount,
           SUM(CAST(release_key AS bigint)) AS release_sum, SUM(CAST(organisation_key AS bigint)) AS organisation_sum,
           SUM(CAST(current_department_key AS bigint)) AS department_sum, SUM(CAST(segment_key AS bigint)) AS segment_sum,
           SUM(CAST(account_key AS bigint)) AS account_sum, SUM(CAST(control_budget_key AS bigint)) AS control_budget_sum,
           SUM(CAST(period_key AS bigint)) AS period_sum, SUM(CAST(scenario_key AS bigint)) AS scenario_sum,
           SUM(CAST(revision_no AS bigint)) AS revision_sum, SUM(CAST(replica_id AS bigint)) AS replica_sum,
           SUM(CAST(is_replica AS bigint)) AS is_replica_sum
    FROM scale.fact_outturn
), v AS (
    SELECT COUNT_BIG(*) AS n, SUM(amount_delta) AS amount,
           SUM(CAST(release_key AS bigint)) AS release_sum, SUM(CAST(organisation_key AS bigint)) AS organisation_sum,
           SUM(CAST(current_department_key AS bigint)) AS department_sum, SUM(CAST(segment_key AS bigint)) AS segment_sum,
           SUM(CAST(account_key AS bigint)) AS account_sum, SUM(CAST(control_budget_key AS bigint)) AS control_budget_sum,
           SUM(CAST(period_key AS bigint)) AS period_sum, SUM(CAST(scenario_key AS bigint)) AS scenario_sum,
           SUM(CAST(revision_no AS bigint)) AS revision_sum, SUM(CAST(replica_id AS bigint)) AS replica_sum,
           SUM(CAST(is_replica AS bigint)) AS is_replica_sum
    FROM scale.v_model_fact_outturn
)
SELECT 'the view and the table differ in a row count, the amount total or the sum of a key' AS problem,
       CONCAT('rows ', v.n, ' against ', t.n, '; amount ', v.amount, ' against ', t.amount) AS detail
FROM t CROSS JOIN v
WHERE v.n <> t.n OR v.amount <> t.amount OR v.release_sum <> t.release_sum OR v.organisation_sum <> t.organisation_sum
   OR v.department_sum <> t.department_sum OR v.segment_sum <> t.segment_sum OR v.account_sum <> t.account_sum
   OR v.control_budget_sum <> t.control_budget_sum OR v.period_sum <> t.period_sum OR v.scenario_sum <> t.scenario_sum
   OR v.revision_sum <> t.revision_sum OR v.replica_sum <> t.replica_sum OR v.is_replica_sum <> t.is_replica_sum
UNION ALL
SELECT 'the amount column of the view is not decimal(19,4)', CONCAT(ty.name, '(', c.precision, ',', c.scale, ')')
FROM sys.columns AS c JOIN sys.types AS ty ON ty.user_type_id = c.user_type_id
WHERE c.object_id = OBJECT_ID('scale.v_model_fact_outturn') AND c.name = 'amount_delta'
  AND NOT (ty.name = 'decimal' AND c.precision = 19 AND c.scale = 4)
UNION ALL
SELECT 'a float or real column in the view', c.name
FROM sys.columns AS c JOIN sys.types AS ty ON ty.user_type_id = c.user_type_id
WHERE c.object_id = OBJECT_ID('scale.v_model_fact_outturn') AND ty.name IN ('float', 'real')
UNION ALL
SELECT 'the view description does not begin SCALE REPLICA', 'scale.v_model_fact_outturn'
WHERE NOT EXISTS (SELECT 1 FROM sys.extended_properties AS e
                  WHERE e.class = 1 AND e.major_id = OBJECT_ID('scale.v_model_fact_outturn') AND e.minor_id = 0 AND e.name = 'MS_Description'
                    AND CAST(e.value AS nvarchar(4000)) LIKE 'SCALE REPLICA%');
