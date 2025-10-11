-- Tables without primary key
SELECT n.nspname AS schema, c.relname AS table
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
LEFT JOIN (
  SELECT conrelid FROM pg_constraint WHERE contype = 'p'
) p ON p.conrelid = c.oid
WHERE c.relkind = 'r' AND p.conrelid IS NULL AND n.nspname NOT IN ('pg_catalog','information_schema');
