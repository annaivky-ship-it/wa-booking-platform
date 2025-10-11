-- RLS not enabled
SELECT schemaname, tablename FROM pg_tables
WHERE schemaname NOT IN ('pg_catalog','information_schema')
AND tablename NOT LIKE 'pg_%'
AND tablename NOT IN (
  SELECT relname FROM pg_class c
  JOIN pg_namespace n ON n.oid=c.relnamespace
  WHERE relrowsecurity = true
);
