-- scope: scale
-- scale.fact_outturn: SCALE REPLICA of dw.fact_outturn, for performance testing only.
-- Built by `ukfr scale build --factor N`, never by `ukfr build`. This file creates the empty table, the next file fills it.
--
-- It has the columns and types of dw.fact_outturn, in the same order, plus
--   replica_id   0 = the real copy, 1 .. N-1 = the replicas
--   is_replica   1 when replica_id > 0 (a check constraint keeps the two in step)
-- Every key and every amount is the real value, unchanged, in every replica, so a total over all replicas is exactly
-- N times the real total. The replica key only makes the rows distinct. No amount is perturbed: an exact copy gives a
-- tie that can be checked (sql/tests/961 to 964), and noise would give nothing a test could prove.
-- Nothing reads this table except the scale model's own queries: sql/tests/964 and pipeline/tests/test_scale_files.py
-- fail if a table, a view, a model partition or a report in the real warehouse names it.

DROP TABLE IF EXISTS scale.fact_outturn;
GO

CREATE TABLE scale.fact_outturn (
    release_key             int           NOT NULL,
    organisation_key        int           NOT NULL,
    department_key          int           NOT NULL,
    current_department_key  int           NOT NULL,
    segment_key             int           NOT NULL,
    account_key             int           NOT NULL,
    control_budget_key      int           NOT NULL,
    period_key              int           NOT NULL,
    scenario_key            int           NOT NULL,
    amount_delta            decimal(19,4) NOT NULL,
    revision_no             smallint      NOT NULL,
    dq_issue_id             int           NULL,
    replica_id              smallint      NOT NULL,
    is_replica              bit           NOT NULL,
    CONSTRAINT ck_scale_fact_outturn_replica CHECK (replica_id >= 0 AND is_replica = CASE WHEN replica_id > 0 THEN 1 ELSE 0 END)
);
GO
CREATE CLUSTERED COLUMNSTORE INDEX cci_scale_fact_outturn ON scale.fact_outturn;
GO

EXEC sys.sp_addextendedproperty @name = N'MS_Description',
    @value = N'SCALE REPLICA of dw.fact_outturn, for performance testing only. Every row is a copy of a real row with the keys and the amount unchanged; replica_id 0 is the real copy and replica_id 1 and above are exact repeats of it, so a total over all replicas is N times the real total. It is not a forecast, not a source and never part of a real total. Built by `ukfr scale build`, not by `ukfr build`.',
    @level0type = N'SCHEMA', @level0name = N'scale', @level1type = N'TABLE', @level1name = N'fact_outturn';
GO
EXEC sys.sp_addextendedproperty @name = N'MS_Description',
    @value = N'0 for the real copy, 1 to N-1 for the replicas. Exists only to make the repeated rows distinct.',
    @level0type = N'SCHEMA', @level0name = N'scale', @level1type = N'TABLE', @level1name = N'fact_outturn',
    @level2type = N'COLUMN', @level2name = N'replica_id';
GO
EXEC sys.sp_addextendedproperty @name = N'MS_Description',
    @value = N'1 when replica_id is above 0, that is, when the row is a repeat and not the real row.',
    @level0type = N'SCHEMA', @level0name = N'scale', @level1type = N'TABLE', @level1name = N'fact_outturn',
    @level2type = N'COLUMN', @level2name = N'is_replica';
GO

-- one row per build: what the build did, so the evidence is the table's own account of itself
DROP TABLE IF EXISTS audit.scale_build;
GO
CREATE TABLE audit.scale_build (
    factor          int            NOT NULL,
    row_count       bigint         NOT NULL,
    real_rows       bigint         NOT NULL,
    scale_total     decimal(38,4)  NOT NULL,
    real_total      decimal(38,4)  NOT NULL,
    load_seconds    decimal(10,1)  NOT NULL,
    table_size_mb   decimal(12,1)  NULL,
    data_size_mb    decimal(12,1)  NULL,
    row_groups      int            NULL,
    compressed_row_groups int      NULL,
    CONSTRAINT pk_audit_scale_build PRIMARY KEY (factor)
);
GO
