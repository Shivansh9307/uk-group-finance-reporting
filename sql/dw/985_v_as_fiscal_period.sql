-- scope: full
-- The Analysis Services side-car reads views, one per model table (docs/analysis-services.md). This is the first:
--   dw.v_as_fiscal_period   dw.dim_period, the columns the side-car model keeps
-- The five v_as_* views (985 to 989) sit in sql/dw/ so that they read the warehouse tables by their usual names. They are
-- created in the side-car database by `ukfr as-sidecar create`, which runs these files there; a full build of the main
-- database also creates them, where nothing reads them. No business rule lives here.
-- Why `-- scope: full` although they read only tables that a committed-scope build also creates: to keep them out of CI's
-- committed build, which has no use for them. The framework has no scope for a side-car file and I did not add one. In a
-- full build they are harmless; nothing in the warehouse or the semantic model reads them.

DROP VIEW IF EXISTS dw.v_as_fiscal_period;
GO
CREATE VIEW dw.v_as_fiscal_period
AS
SELECT period_key, financial_year, period, period_label, month_name, month_start_date, fiscal_quarter
FROM dw.dim_period;
GO
