-- scope: scale
-- scale.v_model_fact_outturn: the detail table of the scale model, a model-shaped view over the SCALE REPLICA.
-- It is the shape of dw.v_model_fact_outturn for the keys that the scale model's dimensions use (release, organisation,
-- current department, sub-segment, account, control budget, period and scenario), plus the amount, the revision number
-- and the two replica columns. It has no join and no filter, so the scale model reads the replica row for row.
-- Left out on purpose: the Spending Review group key and the estimated-mapping flag (they need two joins to tables of
-- the real warehouse, which would add work to every DirectQuery scan and say nothing about aggregations) and the data
-- quality key (the scale model has no such dimension).
-- Nothing in the real warehouse or the real model reads this view; sql/tests/964 and pipeline/tests/test_scale_files.py
-- fail if anything does.

DROP VIEW IF EXISTS scale.v_model_fact_outturn;
GO
CREATE VIEW scale.v_model_fact_outturn
AS
SELECT release_key, organisation_key, current_department_key, segment_key, account_key, control_budget_key,
       period_key, scenario_key, amount_delta, revision_no, replica_id, is_replica
FROM scale.fact_outturn;
GO
EXEC sys.sp_addextendedproperty @name = N'MS_Description',
    @value = N'SCALE REPLICA, test rig, not data: the detail table of the scale model, scale.fact_outturn with the keys the scale model relates to, no join and no filter. Read only by the scale model.',
    @level0type = N'SCHEMA', @level0name = N'scale', @level1type = N'VIEW', @level1name = N'v_model_fact_outturn';
GO
