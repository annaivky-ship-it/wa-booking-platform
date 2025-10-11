-- Columns nullable but likely should be NOT NULL (heuristic)
SELECT table_schema, table_name, column_name, data_type
FROM information_schema.columns
WHERE is_nullable = 'YES'
  AND table_schema NOT IN ('pg_catalog','information_schema')
  AND column_name IN ('email','status','created_at','updated_at');
