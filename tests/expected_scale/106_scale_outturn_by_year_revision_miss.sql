-- Independent of the model: the replica summed on the financial year of the period and the revision number of the line.
SELECT p.financial_year AS [Financial Year], f.revision_no AS [Revision Number], CAST(SUM(f.amount_delta) AS decimal(38, 4)) AS outturn
FROM scale.fact_outturn AS f
JOIN dw.dim_period AS p ON p.period_key = f.period_key
GROUP BY p.financial_year, f.revision_no
ORDER BY p.financial_year, f.revision_no;
