-- test: scale.fact_outturn holds N times the rows of dw.fact_outturn, its replica ids are exactly 0 to N-1, every replica has the real row count, amount sum, key sums and row checksum, and audit.scale_build records the same factor, rows and totals
-- requires: scale.fact_outturn, audit.scale_build
WITH rw AS (
    SELECT COUNT_BIG(*) AS n_rows, SUM(amount_delta) AS amount,
           SUM(CAST(release_key AS bigint)) AS k1, SUM(CAST(organisation_key AS bigint)) AS k2, SUM(CAST(department_key AS bigint)) AS k3,
           SUM(CAST(current_department_key AS bigint)) AS k4, SUM(CAST(segment_key AS bigint)) AS k5, SUM(CAST(account_key AS bigint)) AS k6,
           SUM(CAST(control_budget_key AS bigint)) AS k7, SUM(CAST(period_key AS bigint)) AS k8, SUM(CAST(scenario_key AS bigint)) AS k9,
           SUM(CAST(revision_no AS bigint)) AS k10, SUM(CAST(ISNULL(dq_issue_id, -1) AS bigint)) AS k11,
           SUM(CAST(CHECKSUM(release_key, organisation_key, department_key, current_department_key, segment_key, account_key,
                             control_budget_key, period_key, scenario_key, amount_delta, revision_no, ISNULL(dq_issue_id, -1)) AS bigint)) AS ck
    FROM dw.fact_outturn
), rep AS (
    SELECT replica_id, COUNT_BIG(*) AS n_rows, SUM(amount_delta) AS amount,
           SUM(CAST(release_key AS bigint)) AS k1, SUM(CAST(organisation_key AS bigint)) AS k2, SUM(CAST(department_key AS bigint)) AS k3,
           SUM(CAST(current_department_key AS bigint)) AS k4, SUM(CAST(segment_key AS bigint)) AS k5, SUM(CAST(account_key AS bigint)) AS k6,
           SUM(CAST(control_budget_key AS bigint)) AS k7, SUM(CAST(period_key AS bigint)) AS k8, SUM(CAST(scenario_key AS bigint)) AS k9,
           SUM(CAST(revision_no AS bigint)) AS k10, SUM(CAST(ISNULL(dq_issue_id, -1) AS bigint)) AS k11,
           SUM(CAST(CHECKSUM(release_key, organisation_key, department_key, current_department_key, segment_key, account_key,
                             control_budget_key, period_key, scenario_key, amount_delta, revision_no, ISNULL(dq_issue_id, -1)) AS bigint)) AS ck
    FROM scale.fact_outturn
    GROUP BY replica_id
), n AS (
    SELECT COUNT(*) AS replicas, MIN(replica_id) AS lowest, MAX(replica_id) AS highest FROM rep
)
SELECT 'the row count is not N times the real row count' AS problem,
       CONCAT((SELECT SUM(n_rows) FROM rep), ' rows, ', n.replicas, ' replicas, ', rw.n_rows, ' real rows') AS detail
FROM n CROSS JOIN rw
WHERE (SELECT SUM(n_rows) FROM rep) <> n.replicas * rw.n_rows
UNION ALL
SELECT 'the replica ids are not exactly 0 to N-1', CONCAT(n.lowest, ' to ', n.highest, ' over ', n.replicas, ' replicas')
FROM n WHERE n.lowest <> 0 OR n.highest <> n.replicas - 1
UNION ALL
SELECT 'a replica differs from the real rows in count, amount, key sums or checksum', CONCAT('replica ', rep.replica_id)
FROM rep CROSS JOIN rw
WHERE rep.n_rows <> rw.n_rows OR rep.amount <> rw.amount OR rep.k1 <> rw.k1 OR rep.k2 <> rw.k2 OR rep.k3 <> rw.k3
   OR rep.k4 <> rw.k4 OR rep.k5 <> rw.k5 OR rep.k6 <> rw.k6 OR rep.k7 <> rw.k7 OR rep.k8 <> rw.k8 OR rep.k9 <> rw.k9
   OR rep.k10 <> rw.k10 OR rep.k11 <> rw.k11 OR rep.ck <> rw.ck
UNION ALL
SELECT 'audit.scale_build does not record the table as it is', CONCAT('factor ', b.factor, ', rows ', b.row_count, ', real rows ', b.real_rows)
FROM audit.scale_build AS b CROSS JOIN n CROSS JOIN rw
WHERE (SELECT COUNT(*) FROM audit.scale_build) <> 1
   OR b.factor <> n.replicas OR b.row_count <> (SELECT SUM(n_rows) FROM rep) OR b.real_rows <> rw.n_rows
   OR b.scale_total <> (SELECT SUM(amount) FROM rep) OR b.real_total <> rw.amount
UNION ALL
SELECT 'audit.scale_build has no row', NULL
WHERE NOT EXISTS (SELECT 1 FROM audit.scale_build);
