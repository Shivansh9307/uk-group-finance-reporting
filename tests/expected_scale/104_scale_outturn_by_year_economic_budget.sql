-- Independent of the model: the replica summed on the financial year of the period and the economic budget of the account (dw.dim_account).
SELECT p.financial_year AS [Financial Year], a.economic_budget AS [Economic Budget], CAST(SUM(f.amount_delta) AS decimal(38, 4)) AS outturn
FROM scale.fact_outturn AS f
JOIN dw.dim_period AS p ON p.period_key = f.period_key
JOIN dw.dim_account AS a ON a.account_key = f.account_key
GROUP BY p.financial_year, a.economic_budget
ORDER BY p.financial_year, a.economic_budget;
