-- test: as of every release, the last full year and the closed years are what was known on that release's publication date: the newest year whose year-end release was published on or before it, found from first_published (the view orders releases by release_seq, so a release loaded out of order, or a year-end release published after the next year's first release, makes the two routes disagree)
WITH known AS (
    SELECT r.release_key,
           (SELECT TOP (1) e.financial_year FROM dw.dim_release AS e
            WHERE e.is_year_end_release = 1 AND e.first_published <= r.first_published
            ORDER BY e.first_published DESC) AS full_year
    FROM dw.dim_release AS r
), known_start AS (
    SELECT k.release_key, k.full_year, y.fiscal_year_start AS full_year_start
    FROM known AS k
    LEFT JOIN dw.v_financial_year_list AS y ON y.financial_year = k.full_year
)
SELECT 'the last full year differs from the year-end releases published by the release date' AS problem,
       CAST(p.release_key AS varchar(20)) + ': ' + COALESCE(p.last_full_year, 'none') + ' against '
           + COALESCE(k.full_year, 'none') AS detail
FROM dw.v_reporting_position AS p
JOIN known_start AS k ON k.release_key = p.release_key
WHERE COALESCE(p.last_full_year, '') <> COALESCE(k.full_year, '')
UNION ALL
SELECT 'a year is flagged closed, or not, against the year-end releases published by the release date',
       CAST(f.release_key AS varchar(20)) + ': ' + f.financial_year
FROM dw.v_reporting_year_flag AS f
JOIN known_start AS k ON k.release_key = f.release_key
JOIN dw.v_financial_year_list AS y ON y.financial_year = f.financial_year
WHERE f.is_closed_year <> CASE WHEN y.fiscal_year_start <= k.full_year_start THEN 1 ELSE 0 END;
