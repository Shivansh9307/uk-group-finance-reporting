-- test: no table, view, function or procedure outside the scale schema references an object in the scale schema (a check constraint on a scale table is not a reader), so no dw, stg or audit object and no dw.v_model_ view can carry the replica into a real total
SELECT 'an object reads the scale schema' AS problem,
       OBJECT_SCHEMA_NAME(d.referencing_id) + '.' + OBJECT_NAME(d.referencing_id) AS detail,
       COALESCE(d.referenced_schema_name + '.' + d.referenced_entity_name, '?') AS reads
FROM sys.sql_expression_dependencies AS d
JOIN sys.objects AS o ON o.object_id = d.referencing_id
WHERE d.referenced_schema_name = 'scale'
  AND o.type <> 'C'
  AND o.schema_id <> SCHEMA_ID('scale')
UNION ALL
SELECT 'a view or procedure text names the scale schema', OBJECT_SCHEMA_NAME(m.object_id) + '.' + OBJECT_NAME(m.object_id), 'definition text'
FROM sys.sql_modules AS m
JOIN sys.objects AS o ON o.object_id = m.object_id
WHERE o.schema_id <> SCHEMA_ID('scale') AND (m.definition LIKE '%scale.fact_outturn%' OR m.definition LIKE '%[[]scale].%')
UNION ALL
SELECT 'a foreign key points at a scale table', OBJECT_NAME(fk.parent_object_id), OBJECT_NAME(fk.referenced_object_id)
FROM sys.foreign_keys AS fk WHERE OBJECT_SCHEMA_NAME(fk.referenced_object_id) = 'scale';
