-- ============================================================================
-- SUPABASE DATABASE VALIDATION QUERIES
-- Project: lpnvtoyspqumesilsgra (WA Booking Platform)
-- Generated: 2025-10-11
-- ============================================================================

-- Query 1: Tables without primary key
-- Expected: None (all tables should have PKs)
\echo '\n=== QUERY 1: Tables without primary key ==='
SELECT n.nspname AS schema, c.relname AS table
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
LEFT JOIN (
  SELECT conrelid FROM pg_constraint WHERE contype = 'p'
) p ON p.conrelid = c.oid
WHERE c.relkind = 'r' AND p.conrelid IS NULL
  AND n.nspname NOT IN ('pg_catalog','information_schema');

-- Query 2: Foreign keys without supporting index
-- Expected: None (all FKs should have indexes for performance)
\echo '\n=== QUERY 2: Foreign keys without supporting index ==='
SELECT
  tc.table_schema, tc.table_name, kcu.column_name,
  ccu.table_name AS referenced_table,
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

-- Query 3: Duplicate indexes
-- Expected: None (remove redundant indexes)
\echo '\n=== QUERY 3: Duplicate indexes ==='
WITH idx AS (
  SELECT indexrelid::regclass AS index_name, indrelid::regclass AS table_name, indkey
  FROM pg_index WHERE indisvalid AND NOT indisprimary
)
SELECT a.table_name, a.index_name AS idx1, b.index_name AS idx2
FROM idx a
JOIN idx b ON a.table_name = b.table_name
  AND a.index_name < b.index_name
  AND a.indkey = b.indkey
ORDER BY a.table_name;

-- Query 4: Columns nullable but likely should be NOT NULL
-- Expected: Few or none (critical columns should be NOT NULL)
\echo '\n=== QUERY 4: Nullable critical columns ==='
SELECT table_schema, table_name, column_name, data_type
FROM information_schema.columns
WHERE is_nullable = 'YES'
  AND table_schema = 'public'
  AND column_name IN ('email','status','created_at','updated_at');

-- Query 5: Tables without RLS enabled
-- Expected: admins, user_roles (all others should have RLS)
\echo '\n=== QUERY 5: Tables without RLS enabled ==='
SELECT schemaname, tablename FROM pg_tables
WHERE schemaname = 'public'
AND tablename NOT IN (
  SELECT relname FROM pg_class c
  JOIN pg_namespace n ON n.oid=c.relnamespace
  WHERE relrowsecurity = true AND n.nspname = 'public'
);

-- Query 6: RLS policies count per table
-- Expected: Each table with RLS should have explicit policies
\echo '\n=== QUERY 6: RLS policies count per table ==='
SELECT
  schemaname,
  tablename,
  COUNT(*) as policy_count
FROM pg_policies
WHERE schemaname = 'public'
GROUP BY schemaname, tablename
ORDER BY tablename;

-- Query 7: Tables with RLS enabled but NO policies
-- Expected: None (RLS without policies = no access)
\echo '\n=== QUERY 7: Tables with RLS enabled but NO policies ==='
SELECT c.relname AS table_name
FROM pg_class c
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE c.relrowsecurity = true
  AND n.nspname = 'public'
  AND NOT EXISTS (
    SELECT 1 FROM pg_policies p
    WHERE p.schemaname = 'public'
    AND p.tablename = c.relname
  );

-- Query 8: Check for missing indexes on FK columns
-- Expected: service_id in bookings should have an index
\echo '\n=== QUERY 8: Foreign key columns and their indexes ==='
SELECT
  tc.table_name,
  kcu.column_name,
  CASE
    WHEN EXISTS (
      SELECT 1 FROM pg_indexes i
      WHERE i.schemaname = tc.table_schema
        AND i.tablename = tc.table_name
        AND i.indexdef ILIKE '%' || kcu.column_name || '%'
    ) THEN 'INDEXED'
    ELSE 'MISSING INDEX'
  END AS index_status
FROM information_schema.table_constraints tc
JOIN information_schema.key_column_usage kcu
  ON tc.constraint_name = kcu.constraint_name
  AND tc.table_schema = kcu.table_schema
WHERE tc.constraint_type = 'FOREIGN KEY'
  AND tc.table_schema = 'public'
ORDER BY tc.table_name, kcu.column_name;

-- Query 9: Check grant ALL to anon/authenticated (SECURITY ISSUE)
-- Expected: Should be controlled via RLS, not broad grants
\echo '\n=== QUERY 9: Broad grants to anon/authenticated roles ==='
SELECT
  grantee,
  table_schema,
  table_name,
  string_agg(privilege_type, ', ') as privileges
FROM information_schema.table_privileges
WHERE table_schema = 'public'
  AND grantee IN ('anon', 'authenticated')
GROUP BY grantee, table_schema, table_name
ORDER BY table_name, grantee;

-- Query 10: Unique constraints and indexes
-- Expected: Unique constraints where needed (email, phone combinations, etc.)
\echo '\n=== QUERY 10: Unique constraints ==='
SELECT
  tc.table_name,
  tc.constraint_name,
  kcu.column_name
FROM information_schema.table_constraints tc
JOIN information_schema.key_column_usage kcu
  ON tc.constraint_name = kcu.constraint_name
  AND tc.table_schema = kcu.table_schema
WHERE tc.constraint_type = 'UNIQUE'
  AND tc.table_schema = 'public'
ORDER BY tc.table_name;
