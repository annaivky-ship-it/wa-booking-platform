-- Duplicate indexes
WITH idx AS (
  SELECT indexrelid::regclass AS index_name, indrelid::regclass AS table_name, indkey
  FROM pg_index WHERE indisvalid AND NOT indisprimary
)
SELECT a.table_name, a.index_name AS idx1, b.index_name AS idx2
FROM idx a
JOIN idx b ON a.table_name = b.table_name AND a.index_name <> b.index_name AND a.indkey = b.indkey
ORDER BY a.table_name;
