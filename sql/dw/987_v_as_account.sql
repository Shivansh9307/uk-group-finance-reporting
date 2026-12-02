-- scope: full
-- dw.v_as_account   dw.dim_account, the columns the Analysis Services side-car model keeps (see 985).

DROP VIEW IF EXISTS dw.v_as_account;
GO
CREATE VIEW dw.v_as_account
AS
SELECT account_key, economic_category_code, economic_category_name, economic_category_label, economic_budget, flow
FROM dw.dim_account;
GO
