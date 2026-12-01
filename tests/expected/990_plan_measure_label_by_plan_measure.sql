-- requires: audit.plan_variance_reconciliation
-- Independent of the model: the labels are written here from the plan measure codes (RDEL_EX_DEPN is resource DEL
-- excluding depreciation, CDEL capital DEL, RAME resource AME, CAME capital AME) and the rows are counted in the audit
-- table as the build wrote it.
SELECT measure,
       CASE measure WHEN 'RDEL_EX_DEPN' THEN 'Resource DEL excl. depreciation' WHEN 'CDEL' THEN 'Capital DEL'
                    WHEN 'RAME' THEN 'Resource AME' WHEN 'CAME' THEN 'Capital AME' END AS label,
       COUNT(*) AS n
FROM audit.plan_variance_reconciliation
GROUP BY measure
ORDER BY measure;
