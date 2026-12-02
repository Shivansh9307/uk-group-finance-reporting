-- scope: full
-- dw.v_as_fact_outturn   dw.fact_outturn, the real revision deltas, with the keys the side-car model relates (see 985).
-- It keeps one row of the fact for each row of the table: no join, no filter, so a month's partition query
-- (WHERE period_key = <key>) returns exactly the rows of that fiscal month and the partitions add up to the table.
-- Amounts are GBP thousands, spending positive, income negative, DECIMAL(19,4). Real rows only.

DROP VIEW IF EXISTS dw.v_as_fact_outturn;
GO
CREATE VIEW dw.v_as_fact_outturn
AS
SELECT release_key, current_department_key, account_key, period_key, amount_delta, revision_no
FROM dw.fact_outturn;
GO
