-- scope: scale
-- Fills scale.fact_outturn with N copies of dw.fact_outturn and records the build in audit.scale_build.
-- N comes from the session value `ukfr_scale_factor`, which `ukfr scale build` sets before it runs these files.
-- The load is set-based: one INSERT ... SELECT per block of replicas, straight from dw.fact_outturn, with TABLOCK so
-- that the rows go into compressed row groups with minimal logging (the build database is in the SIMPLE recovery
-- model). Nothing passes through Python.

DECLARE @factor int = TRY_CONVERT(int, SESSION_CONTEXT(N'ukfr_scale_factor'));
DECLARE @real_rows bigint = (SELECT COUNT_BIG(*) FROM dw.fact_outturn);
IF @factor IS NULL OR @factor < 1 OR @factor > 32767
    THROW 50001, 'the scale factor is not set or is outside 1 to 32767 (run `ukfr scale build --factor N`)', 1;
IF @real_rows = 0
    THROW 50002, 'dw.fact_outturn is empty: build the warehouse before the scale replica', 1;
IF EXISTS (SELECT 1 FROM scale.fact_outturn)
    THROW 50003, 'scale.fact_outturn is not empty', 1;

DECLARE @block int = 8;          -- replicas per INSERT: about 5 million rows at the full-scope size of the real fact
DECLARE @from int = 0, @to int;
DECLARE @t0 datetime2(3) = SYSUTCDATETIME();

WHILE @from < @factor
BEGIN
    SET @to = CASE WHEN @from + @block < @factor THEN @from + @block ELSE @factor END - 1;

    INSERT INTO scale.fact_outturn WITH (TABLOCK)
        (release_key, organisation_key, department_key, current_department_key, segment_key, account_key,
         control_budget_key, period_key, scenario_key, amount_delta, revision_no, dq_issue_id, replica_id, is_replica)
    SELECT f.release_key, f.organisation_key, f.department_key, f.current_department_key, f.segment_key, f.account_key,
           f.control_budget_key, f.period_key, f.scenario_key, f.amount_delta, f.revision_no, f.dq_issue_id,
           CAST(g.value AS smallint), CAST(CASE WHEN g.value > 0 THEN 1 ELSE 0 END AS bit)
    FROM GENERATE_SERIES(@from, @to) AS g
    CROSS JOIN dw.fact_outturn AS f;

    SET @from = @to + 1;
END;

DECLARE @seconds decimal(10,1) = CAST(DATEDIFF_BIG(millisecond, @t0, SYSUTCDATETIME()) AS decimal(18,3)) / 1000.0;

INSERT INTO audit.scale_build (factor, row_count, real_rows, scale_total, real_total, load_seconds)
SELECT @factor,
       (SELECT COUNT_BIG(*) FROM scale.fact_outturn),
       @real_rows,
       (SELECT SUM(amount_delta) FROM scale.fact_outturn),
       (SELECT SUM(amount_delta) FROM dw.fact_outturn),
       @seconds;
GO

-- the size sp_spaceused reports for the table: reserved (everything the table holds) and data
CREATE TABLE #space (name sysname, [rows] varchar(30), reserved varchar(30), data varchar(30), index_size varchar(30), unused varchar(30));
INSERT INTO #space EXEC sys.sp_spaceused N'scale.fact_outturn';
UPDATE b
SET table_size_mb = CAST(CAST(REPLACE(s.reserved, ' KB', '') AS decimal(18,1)) / 1024.0 AS decimal(12,1)),
    data_size_mb  = CAST(CAST(REPLACE(s.data, ' KB', '') AS decimal(18,1)) / 1024.0 AS decimal(12,1))
FROM audit.scale_build AS b CROSS JOIN #space AS s;
DROP TABLE #space;
GO

-- the row groups of the table, from the storage statistics: how many, and how many are compressed (not open or closed delta stores)
UPDATE audit.scale_build
SET row_groups = (SELECT COUNT(*) FROM sys.dm_db_column_store_row_group_physical_stats
                  WHERE object_id = OBJECT_ID(N'scale.fact_outturn') AND state_desc <> 'TOMBSTONE'),
    compressed_row_groups = (SELECT COUNT(*) FROM sys.dm_db_column_store_row_group_physical_stats
                             WHERE object_id = OBJECT_ID(N'scale.fact_outturn') AND state_desc = 'COMPRESSED');
GO
