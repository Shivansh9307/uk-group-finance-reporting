-- scope: full
-- dw.v_as_department   dw.dim_department, the columns the Analysis Services side-car model keeps (see 985). It is the
-- department of the current structure that fact rows point at through current_department_key; the side-car does not
-- carry the organisation versions.

DROP VIEW IF EXISTS dw.v_as_department;
GO
CREATE VIEW dw.v_as_department
AS
SELECT department_key, department_number, department_name, member_type, is_current
FROM dw.dim_department;
GO
