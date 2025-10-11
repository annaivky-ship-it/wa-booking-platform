-- Foreign keys without supporting index
SELECT
  tc.table_schema, tc.table_name, kcu.column_name, ccu.table_name AS referenced_table,
  ccu.column_name AS referenced_column
FROM information_schema.table_constraints tc
JOIN information_schema.key_column_usage kcu
  ON tc.constraint_name = kcu.constraint_name AND tc.table_schema = kcu.table_schema
JOIN information_schema.constraint_column_usage ccu
  ON ccu.constraint_name = tc.constraint_name AND ccu.table_schema = tc.table_schema
WHERE tc.constraint_type = 'FOREIGN KEY'
AND NOT EXISTS (
  SELECT 1 FROM pg_indexes i
  WHERE i.schemaname = tc.table_schema
    AND i.tablename = tc.table_name
    AND i.indexdef ILIKE '%' || kcu.column_name || '%'
);
