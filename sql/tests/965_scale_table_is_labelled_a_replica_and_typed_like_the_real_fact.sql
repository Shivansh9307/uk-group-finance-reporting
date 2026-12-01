-- test: the scale table's description begins SCALE REPLICA and says it is a copy for performance testing, it has every column of dw.fact_outturn with the same type, precision, scale and nullability plus replica_id and is_replica, there is no float or real column, and replica_id and is_replica agree on every row (that the keys and amounts are unchanged is tested by 961 to 963)
-- requires: scale.fact_outturn
SELECT 'description does not begin SCALE REPLICA or does not say it is a copy for performance testing' AS problem, 'scale.fact_outturn' AS detail
WHERE NOT EXISTS (SELECT 1 FROM sys.extended_properties AS e
                  WHERE e.class = 1 AND e.major_id = OBJECT_ID('scale.fact_outturn') AND e.minor_id = 0 AND e.name = 'MS_Description'
                    AND CAST(e.value AS nvarchar(4000)) LIKE 'SCALE REPLICA%' AND CAST(e.value AS nvarchar(4000)) LIKE '%performance testing%')
UNION ALL
SELECT 'a column of dw.fact_outturn is missing or has another type in the replica', c.name
FROM sys.columns AS c
JOIN sys.columns AS s ON s.object_id = OBJECT_ID('scale.fact_outturn') AND s.name = c.name
WHERE c.object_id = OBJECT_ID('dw.fact_outturn')
  AND (s.user_type_id <> c.user_type_id OR s.precision <> c.precision OR s.scale <> c.scale OR s.is_nullable <> c.is_nullable OR s.max_length <> c.max_length)
UNION ALL
SELECT 'a column of dw.fact_outturn is missing from the replica', c.name
FROM sys.columns AS c
WHERE c.object_id = OBJECT_ID('dw.fact_outturn') AND NOT EXISTS (SELECT 1 FROM sys.columns AS s WHERE s.object_id = OBJECT_ID('scale.fact_outturn') AND s.name = c.name)
UNION ALL
SELECT 'the replica has a column that dw.fact_outturn does not have and that is not replica_id or is_replica', s.name
FROM sys.columns AS s
WHERE s.object_id = OBJECT_ID('scale.fact_outturn') AND s.name NOT IN ('replica_id', 'is_replica')
  AND NOT EXISTS (SELECT 1 FROM sys.columns AS c WHERE c.object_id = OBJECT_ID('dw.fact_outturn') AND c.name = s.name)
UNION ALL
SELECT 'a float or real column', c.name
FROM sys.columns AS c JOIN sys.types AS ty ON ty.user_type_id = c.user_type_id
WHERE c.object_id = OBJECT_ID('scale.fact_outturn') AND ty.name IN ('float', 'real')
UNION ALL
SELECT 'is_replica and replica_id disagree on a row', CONCAT('replica ', replica_id, ', is_replica ', is_replica)
FROM scale.fact_outturn WHERE is_replica <> CASE WHEN replica_id > 0 THEN 1 ELSE 0 END
GROUP BY replica_id, is_replica;
