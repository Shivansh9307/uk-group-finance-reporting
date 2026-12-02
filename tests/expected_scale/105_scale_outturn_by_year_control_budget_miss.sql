-- Independent of the model: the replica summed on the financial year of the period and the control budget name (dw.dim_control_budget).
SELECT p.financial_year AS [Financial Year], c.control_budget AS [Control Budget], CAST(SUM(f.amount_delta) AS decimal(38, 4)) AS outturn
FROM scale.fact_outturn AS f
JOIN dw.dim_period AS p ON p.period_key = f.period_key
JOIN dw.dim_control_budget AS c ON c.control_budget_key = f.control_budget_key
GROUP BY p.financial_year, c.control_budget
ORDER BY p.financial_year, c.control_budget;
