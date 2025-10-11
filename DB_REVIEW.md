# Database Schema Review & Audit Report

**Project:** lpnvtoyspqumesilsgra (WA Booking Platform)
**Date:** 2025-10-11
**Reviewer:** Senior Supabase/Postgres Engineer
**Schema Version:** Pulled from remote production

---

## Executive Summary

The database schema for the WA Booking Platform has been comprehensively audited. While the schema demonstrates good foundational design with proper use of UUIDs, timestamps, and foreign key constraints, there are **CRITICAL SECURITY ISSUES** and several performance/integrity concerns that must be addressed immediately.

### Severity Levels
- 🔴 **CRITICAL**: Security vulnerabilities, data integrity risks
- 🟠 **HIGH**: Performance issues, missing constraints
- 🟡 **MEDIUM**: Code quality, maintainability
- 🔵 **LOW**: Nice-to-have improvements

---

## 🔴 CRITICAL ISSUES

### 1. **GRANT ALL to anon/authenticated Roles (MAJOR SECURITY VULNERABILITY)**

**Location:** Lines 692-760 in schema dump

```sql
GRANT ALL ON TABLE "public"."admins" TO "anon";
GRANT ALL ON TABLE "public"."admins" TO "authenticated";
GRANT ALL ON TABLE "public"."bookings" TO "anon";
GRANT ALL ON TABLE "public"."bookings" TO "authenticated";
-- ... and 9 more tables
```

**Issue:** Every table grants `ALL` privileges (SELECT, INSERT, UPDATE, DELETE) to `anon` and `authenticated` roles. This is a **critical security vulnerability**.

**Impact:**
- Anonymous users can potentially read ALL data
- Authenticated users can modify ANY row (bypassing RLS if policies are missing)
- Admin-only tables (`admins`, `audit_log`) are exposed
- Even with RLS enabled, overly broad grants increase attack surface

**Fix Required:**
- Remove ALL grants
- Grant only necessary privileges per role
- Rely on RLS policies for access control
- Use service_role for admin operations via Edge Functions

---

### 2. **RLS Enabled But NO POLICIES Defined**

**Location:** Lines 482-509 enable RLS, but NO policies are created

```sql
ALTER TABLE "public"."bookings" ENABLE ROW LEVEL SECURITY;
-- But no CREATE POLICY statements anywhere!
```

**Issue:** All 10 tables have RLS enabled, but **zero RLS policies** are defined in the schema dump.

**Impact:**
- With RLS enabled + broad GRANT ALL + no policies = **LOCKED OUT** or **WIDE OPEN** depending on pg defaults
- Users cannot access data through Supabase client (all queries return empty)
- OR if default-allow behavior exists, all data is exposed

**Tables Affected:**
1. `admins`
2. `audit_log`
3. `availability`
4. `blacklist`
5. `bookings`
6. `clients`
7. `payments`
8. `performer_services`
9. `performers`
10. `services`
11. `vetting_applications`

**Fix Required:**
- Define explicit RLS policies for each table
- Policies must match business logic (users own their data, admins have elevated access)
- See `RLS_MATRIX.md` for detailed policy specifications

---

### 3. **Missing Index on bookings.service_id Foreign Key**

**Location:** `bookings` table line 139, FK constraint line 437

```sql
bookings.service_id → services.id (FK exists)
```

**Issue:** `bookings.service_id` is a foreign key but **has no index**. All other FKs have indexes.

**Impact:**
- Slow JOIN queries when filtering bookings by service
- Slow ON DELETE CASCADE when deleting services
- Performance degrades with scale

**Evidence:**
- `bookings_client_idx` exists (line 335)
- `bookings_performer_idx` exists (line 339)
- `idx_bookings_client_id` exists (line 355) ← DUPLICATE!
- `idx_bookings_performer_id` exists (line 359) ← DUPLICATE!
- But no `bookings_service_idx` or `idx_bookings_service_id`

**Fix Required:**
```sql
CREATE INDEX idx_bookings_service_id ON public.bookings(service_id);
```

---

### 4. **Duplicate Indexes (Wasted Storage & Write Performance)**

**Issue:** Multiple indexes are duplicated, wasting storage and slowing writes.

**Duplicates Identified:**

| Table | Duplicate Index 1 | Duplicate Index 2 |
|-------|------------------|------------------|
| `admins` | `admins.user_id` (PK) | `idx_admins_user_id` (line 347) |
| `availability` | `availability_performer_idx` (line 331) | `idx_availability_performer_id` (line 351) |
| `bookings` | `bookings_client_idx` (line 335) | `idx_bookings_client_id` (line 355) |
| `bookings` | `bookings_performer_idx` (line 339) | `idx_bookings_performer_id` (line 359) |
| `clients` | `clients_user_id_idx` (line 343) | `idx_clients_user_id` (line 363) |
| `payments` | `payments_booking_idx` (line 379) | `idx_payments_booking_id` (line 367) |
| `performers` | `performers_user_id_idx` (line 387) | `idx_performers_user_id` (line 375) |

**Impact:**
- **7 redundant indexes** consuming extra storage
- Every INSERT/UPDATE/DELETE pays double index maintenance cost
- No query benefit (identical column coverage)

**Fix Required:**
- Drop the newer `idx_*` indexes (lines 347-375)
- Keep the original indexes (lines 327-395)

---

## 🟠 HIGH PRIORITY ISSUES

### 5. **Missing NOT NULL Constraints on Critical Columns**

**Issue:** Several critical columns allow NULL when they should not.

**Columns Requiring NOT NULL:**

| Table | Column | Current | Should Be | Reason |
|-------|--------|---------|-----------|--------|
| `clients` | `email` | NULL | NOT NULL | Required for contact/vetting |
| `clients` | `phone` | NULL | NOT NULL | Required for WhatsApp booking |
| `blacklist` | `email` or `phone` | NULL | At least one NOT NULL | Must identify blacklisted person |
| `payments` | `method` | NULL | NOT NULL | Must track payment type |
| `payments` | `amount_cents` | NULL | NOT NULL | Must record payment amount |
| `services` | `category` | NULL | NOT NULL | Required for filtering |
| `services` | `base_price` | NULL | NOT NULL | Should be 0 if free, not NULL |

**Fix Required:**
- Migrate existing NULLs to defaults or valid values
- Add NOT NULL constraints
- Consider CHECK constraints for mutual exclusivity (e.g., blacklist must have email OR phone)

---

### 6. **Missing Unique Constraints**

**Issue:** No unique constraints exist beyond primary keys.

**Missing Unique Constraints:**

| Table | Columns | Reason |
|-------|---------|--------|
| `clients` | `email` | Prevent duplicate client accounts |
| `clients` | `phone` | Prevent duplicate phone numbers |
| `performers` | `user_id` | One performer per auth user |
| `performers` | `stage_name` | Prevent name conflicts |
| `services` | `name` | Prevent duplicate service names |
| `user_roles` | `name` | Role names must be unique |

**Current State:**
- Only 1 unique constraint exists: `performer_services_unique` (line 383)

**Fix Required:**
```sql
ALTER TABLE clients ADD CONSTRAINT clients_email_unique UNIQUE (email);
ALTER TABLE clients ADD CONSTRAINT clients_phone_unique UNIQUE (phone);
ALTER TABLE performers ADD CONSTRAINT performers_user_id_unique UNIQUE (user_id);
ALTER TABLE performers ADD CONSTRAINT performers_stage_name_unique UNIQUE (stage_name);
ALTER TABLE services ADD CONSTRAINT services_name_unique UNIQUE (name);
ALTER TABLE user_roles ADD CONSTRAINT user_roles_name_unique UNIQUE (name);
```

---

### 7. **admins Table Uses user_id as Primary Key (Anti-pattern)**

**Location:** `admins` table line 84-89, PK line 267-268

```sql
CREATE TABLE "public"."admins" (
    "user_id" "uuid" NOT NULL
);
ALTER TABLE ONLY "public"."admins" ADD CONSTRAINT "admins_pkey" PRIMARY KEY ("user_id");
```

**Issue:** Using a foreign key column as the primary key creates coupling and limits future flexibility.

**Problems:**
- Cannot have multiple admin roles per user (if business rules change)
- No surrogate ID for audit logging or relationships
- Violates normalization best practices

**Better Design:**
```sql
CREATE TABLE admins (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL UNIQUE REFERENCES auth.users(id) ON DELETE CASCADE,
  role TEXT NOT NULL DEFAULT 'admin', -- e.g., 'super_admin', 'moderator'
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
```

**Fix Required:**
- Breaking change - needs migration path
- Document in `breaking_changes.sql`

---

### 8. **user_roles Table Exists But Is Unused**

**Location:** `user_roles` table line 236-242

```sql
CREATE TABLE "public"."user_roles" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "name" "text" NOT NULL,
    "description" "text",
    ...
);
```

**Issue:** Table defined but:
- No foreign keys reference it
- No data populated
- `admins` table uses direct `user_id` lookup instead of roles
- Suggests incomplete RBAC implementation

**Impact:**
- Dead table consuming space
- Confusing schema design
- RBAC cannot be enforced

**Fix Options:**
1. **Implement full RBAC:**
   - Create `user_role_assignments` junction table
   - Link users → roles → permissions
2. **Remove table if not needed:**
   - If only admin/performer/client roles exist, use simpler model

**Recommendation:** Remove `user_roles` table unless RBAC is actively planned.

---

### 9. **Missing Indexes for Query Performance**

**Issue:** Several query patterns lack supporting indexes.

**Missing Indexes:**

| Table | Column(s) | Query Pattern | Impact |
|-------|-----------|---------------|--------|
| `bookings` | `status` | Filter by booking status | Slow admin dashboards |
| `bookings` | `start_ts` | Filter by date range | Slow calendar views |
| `bookings` | `(status, start_ts)` | Combined filters | Slow analytics |
| `performers` | `is_available` | Find available performers | Slow booking searches |
| `services` | `active` | Filter active services | Slow service lists |
| `vetting_applications` | `status` | Admin queue filtering | Slow vetting workflows |
| `payments` | `status` | Find unverified payments | Slow payment reviews |
| `audit_log` | `actor_user_id` | User activity reports | Slow audits |

**Fix Required:**
```sql
CREATE INDEX idx_bookings_status ON bookings(status);
CREATE INDEX idx_bookings_start_ts ON bookings(start_ts);
CREATE INDEX idx_bookings_status_start_ts ON bookings(status, start_ts);
CREATE INDEX idx_performers_is_available ON performers(is_available) WHERE is_available = true;
CREATE INDEX idx_services_active ON services(active) WHERE active = true;
CREATE INDEX idx_vetting_status ON vetting_applications(status);
CREATE INDEX idx_payments_status ON payments(status);
CREATE INDEX idx_audit_actor ON audit_log(actor_user_id);
```

---

## 🟡 MEDIUM PRIORITY ISSUES

### 10. **Inconsistent Timestamp Column Naming**

**Issue:** Timestamp columns use different naming conventions.

**Examples:**
- `bookings.created_at` / `updated_at` ✅ Correct
- `audit_log.ts` ❌ Should be `created_at`
- `vetting_applications.submission_ts` ❌ Should be `created_at` or `submitted_at`
- `vetting_applications.decision_ts` ✅ Acceptable (specific event)
- `availability.start_ts` / `end_ts` ✅ Acceptable (duration)

**Fix Required:**
- Rename `audit_log.ts` → `created_at`
- Rename `vetting_applications.submission_ts` → `submitted_at`

---

### 11. **Missing updated_at Triggers**

**Issue:** Only 2 tables have `updated_at` auto-update triggers.

**Tables WITH triggers:**
- `bookings` (line 399)
- `performers` (line 403)

**Tables with `updated_at` column but NO trigger:**
- `user_roles`

**Tables that SHOULD have `updated_at`:**
- `clients`
- `services`
- `performer_services`

**Fix Required:**
```sql
-- Add updated_at column + trigger to missing tables
ALTER TABLE clients ADD COLUMN updated_at TIMESTAMPTZ NOT NULL DEFAULT now();
CREATE TRIGGER clients_set_updated_at BEFORE UPDATE ON clients
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- Repeat for services, performer_services
```

---

### 12. **No Soft Delete Pattern**

**Issue:** All deletes are hard deletes via `ON DELETE CASCADE`.

**Impact:**
- Cannot recover accidentally deleted data
- Cannot audit who deleted what
- Cannot implement "trash" functionality
- GDPR compliance harder (need to preserve audit trail)

**Recommendation:**
- Add `deleted_at TIMESTAMPTZ` column to key tables
- Add `deleted_by UUID` for audit trail
- Use soft delete in app logic
- Add indexes: `WHERE deleted_at IS NULL`

**Tables to Consider:**
- `bookings` (preserve history)
- `clients` (audit requirement)
- `performers` (preserve history)

---

## 🔵 LOW PRIORITY ISSUES

### 13. **Extension Usage Review**

**Current Extensions:**
- `pg_net` (line 16) - For HTTP requests
- `pg_graphql` (line 32) - For GraphQL API
- `pg_stat_statements` (line 39) - Query performance monitoring ✅
- `pgcrypto` (line 46) - Cryptographic functions
- `supabase_vault` (line 53) - Secrets management
- `uuid-ossp` (line 60) - UUID generation

**Issue:** `uuid-ossp` is legacy. Postgres 13+ has native `gen_random_uuid()`.

**Current Usage:**
- Most tables use `extensions.uuid_generate_v4()` (legacy)
- `user_roles` uses `gen_random_uuid()` (correct)

**Fix Required:**
- Replace `extensions.uuid_generate_v4()` with `gen_random_uuid()` in defaults
- Consider removing `uuid-ossp` extension after migration

---

### 14. **Missing Composite Indexes for Complex Queries**

**Potential Optimizations:**

| Table | Columns | Use Case |
|-------|---------|----------|
| `bookings` | `(performer_id, status, start_ts)` | Performer schedule view |
| `bookings` | `(client_id, status)` | Client booking history |
| `availability` | `(performer_id, start_ts, end_ts)` | Availability checks |

**Fix Required:** Add after profiling actual query patterns.

---

### 15. **No CHECK Constraint on Monetary Values**

**Issue:** `*_cents` columns can be negative (except `services.base_price`).

**Columns Missing Checks:**
- `bookings.total_amount_cents`
- `bookings.deposit_cents`
- `bookings.referral_cents`
- `payments.amount_cents`
- `performer_services.custom_price`

**Fix Required:**
```sql
ALTER TABLE bookings ADD CONSTRAINT bookings_amounts_positive CHECK (
  total_amount_cents >= 0 AND
  deposit_cents >= 0 AND
  referral_cents >= 0
);
ALTER TABLE payments ADD CONSTRAINT payments_amount_positive CHECK (amount_cents >= 0);
```

---

## Schema Statistics

| Metric | Count |
|--------|-------|
| Total Tables | 11 |
| Tables with PKs | 11 ✅ |
| Tables with RLS Enabled | 10 |
| **RLS Policies Defined** | **0** 🔴 |
| Foreign Keys | 14 |
| Indexes (total) | 22 |
| Duplicate Indexes | 7 🟠 |
| Missing FK Indexes | 1 (`bookings.service_id`) 🔴 |
| Triggers | 2 |
| Extensions | 6 |
| Unique Constraints | 1 |
| Check Constraints | 6 |

---

## Migration Priority

### Phase 1: CRITICAL (Deploy Immediately)
1. Remove broad `GRANT ALL` permissions
2. Add RLS policies for all tables
3. Add missing index on `bookings.service_id`
4. Drop 7 duplicate indexes

### Phase 2: HIGH (Next Sprint)
5. Add NOT NULL constraints (after data cleanup)
6. Add unique constraints (email, phone, names)
7. Add performance indexes (status, timestamps)

### Phase 3: MEDIUM (Next Month)
8. Standardize timestamp naming
9. Add `updated_at` triggers to all tables
10. Consider soft delete pattern

### Phase 4: LOW (Backlog)
11. Migrate to `gen_random_uuid()`
12. Add CHECK constraints on money columns
13. Optimize composite indexes based on profiling

---

## Next Steps

1. ✅ Review this document
2. ⏳ Generate migration files in `supabase/migrations/`
3. ⏳ Create `RLS_MATRIX.md` with policy specifications
4. ⏳ Create `CHANGELOG.md` with human-readable changes
5. ⏳ Test migrations locally via `supabase db reset`
6. ⏳ Review and approve before `supabase db push`

---

## Notes

- **No destructive changes** will be applied without explicit confirmation
- All migrations are **idempotent** (safe to run multiple times)
- Breaking changes isolated to `breaking_changes.sql`
- Backup recommended before applying to production

---

**End of Report**
