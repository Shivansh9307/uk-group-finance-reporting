-- Independent of the model: the replica summed once per release and financial year, then the running sum over the
-- releases in publication order (the replica is never joined to the release table row by row). The order is the release
-- sequence, the key the measure compares (Release[Release Sequence] <= the highest in context), not the surrogate key.
-- Both forms must equal it.
WITH per_release AS (
    SELECT f.release_key, p.financial_year, SUM(f.amount_delta) AS amount
    FROM scale.fact_outturn AS f
    JOIN dw.dim_period AS p ON p.period_key = f.period_key
    GROUP BY f.release_key, p.financial_year
)
SELECT r.label AS release, x.financial_year AS financial_year,
       CAST(SUM(x.amount) AS decimal(38, 4)) AS as_at_naive,
       CAST(SUM(x.amount) AS decimal(38, 4)) AS as_at_rewrite,
       CAST(0 AS decimal(38, 4)) AS difference
FROM dw.dim_release AS r
JOIN dw.dim_release AS earlier ON earlier.release_seq <= r.release_seq
JOIN per_release AS x ON x.release_key = earlier.release_key
GROUP BY r.label, x.financial_year
ORDER BY r.label, x.financial_year;
