-- Independent of the model: the replica summed on the financial year of the period and the department number of the
-- current structure. Both measures (aggregation and forced DirectQuery) must equal it, so the difference is 0.
SELECT p.financial_year AS financial_year, d.department_number AS department_number,
       CAST(SUM(f.amount_delta) AS decimal(38, 4)) AS from_aggregation,
       CAST(SUM(f.amount_delta) AS decimal(38, 4)) AS from_directquery,
       CAST(0 AS decimal(38, 4)) AS difference
FROM scale.fact_outturn AS f
JOIN dw.dim_period AS p ON p.period_key = f.period_key
JOIN dw.current_structure_department AS d ON d.department_key = f.current_department_key
GROUP BY p.financial_year, d.department_number
ORDER BY p.financial_year, d.department_number;
