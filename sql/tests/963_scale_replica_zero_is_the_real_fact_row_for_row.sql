-- test: replica 0 of scale.fact_outturn is dw.fact_outturn row for row: every distinct row with its multiplicity is in both, in neither direction is anything left over
-- requires: scale.fact_outturn
SELECT 'in dw.fact_outturn and not in replica 0' AS problem, x.release_key, x.organisation_key, x.segment_key, x.account_key, x.control_budget_key, x.period_key, x.amount_delta, x.n_rows
FROM (
    SELECT release_key, organisation_key, department_key, current_department_key, segment_key, account_key, control_budget_key,
           period_key, scenario_key, amount_delta, revision_no, dq_issue_id, COUNT_BIG(*) AS n_rows
    FROM dw.fact_outturn
    GROUP BY release_key, organisation_key, department_key, current_department_key, segment_key, account_key, control_budget_key,
             period_key, scenario_key, amount_delta, revision_no, dq_issue_id
    EXCEPT
    SELECT release_key, organisation_key, department_key, current_department_key, segment_key, account_key, control_budget_key,
           period_key, scenario_key, amount_delta, revision_no, dq_issue_id, COUNT_BIG(*)
    FROM scale.fact_outturn
    WHERE replica_id = 0
    GROUP BY release_key, organisation_key, department_key, current_department_key, segment_key, account_key, control_budget_key,
             period_key, scenario_key, amount_delta, revision_no, dq_issue_id
) AS x
UNION ALL
SELECT 'in replica 0 and not in dw.fact_outturn', y.release_key, y.organisation_key, y.segment_key, y.account_key, y.control_budget_key, y.period_key, y.amount_delta, y.n_rows
FROM (
    SELECT release_key, organisation_key, department_key, current_department_key, segment_key, account_key, control_budget_key,
           period_key, scenario_key, amount_delta, revision_no, dq_issue_id, COUNT_BIG(*) AS n_rows
    FROM scale.fact_outturn
    WHERE replica_id = 0
    GROUP BY release_key, organisation_key, department_key, current_department_key, segment_key, account_key, control_budget_key,
             period_key, scenario_key, amount_delta, revision_no, dq_issue_id
    EXCEPT
    SELECT release_key, organisation_key, department_key, current_department_key, segment_key, account_key, control_budget_key,
           period_key, scenario_key, amount_delta, revision_no, dq_issue_id, COUNT_BIG(*)
    FROM dw.fact_outturn
    GROUP BY release_key, organisation_key, department_key, current_department_key, segment_key, account_key, control_budget_key,
             period_key, scenario_key, amount_delta, revision_no, dq_issue_id
) AS y;
