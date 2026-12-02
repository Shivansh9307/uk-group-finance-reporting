-- scope: full
-- dw.v_as_release   dw.dim_release, the columns the Analysis Services side-car model keeps (see 985).

DROP VIEW IF EXISTS dw.v_as_release;
GO
CREATE VIEW dw.v_as_release
AS
SELECT release_key, label, display_label, release_seq, financial_year, first_published, is_latest_release
FROM dw.dim_release;
GO
