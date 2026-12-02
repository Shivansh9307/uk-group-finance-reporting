-- Independent of the model: the replica table summed on the financial year of its period (dw.dim_period), not the scale views.
SELECT p.financial_year AS [Financial Year], CAST(SUM(f.amount_delta) AS decimal(38, 4)) AS outturn, COUNT_BIG(*) AS n_rows
FROM scale.fact_outturn AS f
JOIN dw.dim_period AS p ON p.period_key = f.period_key
GROUP BY p.financial_year
ORDER BY p.financial_year;
