# RLS Policy Matrix

**Project:** lpnvtoyspqumesilsgra (WA Booking Platform)
**Date:** 2025-10-11
**Migration:** 20251011_000002_add_rls_policies.sql

This document provides a comprehensive matrix of Row Level Security (RLS) policies for all tables in the database.

---

## Policy Summary

| Table | RLS Enabled | Total Policies | anon Access | authenticated Access | Notes |
|-------|-------------|----------------|-------------|---------------------|-------|
| services | ✅ | 5 | SELECT (active only) | SELECT, INSERT*, UPDATE*, DELETE* | *Admin only |
| performers | ✅ | 5 | SELECT (available only) | SELECT, UPDATE (own/admin) | Admin INSERT only |
| performer_services | ✅ | 8 | SELECT (available performers) | Full CRUD (own/admin) | |
| clients | ✅ | 5 | None | SELECT/UPDATE (own), SELECT (admin) | Self-registration |
| bookings | ✅ | 8 | None | Full access (scoped) | Client, Performer, Admin |
| availability | ✅ | 8 | SELECT (public) | Full CRUD (own/admin) | |
| payments | ✅ | 5 | None | SELECT/INSERT (own), UPDATE (admin) | |
| vetting_applications | ✅ | 4 | None | SELECT/INSERT (own), UPDATE (admin) | |
| admins | ✅ | 1 | None | SELECT (admin only) | No INSERT/UPDATE/DELETE |
| audit_log | ✅ | 2 | None | SELECT (admin), INSERT (all auth) | Append-only |
| blacklist | ✅ | 3 | None | Admin only | |
| **user_roles** | ✅ | 0 | None | None | ⚠️ Table unused, consider removing |

**Total Policies:** 62

---

## Helper Functions

These SECURITY DEFINER functions are used by policies to check authorization:

### `public.is_admin()`
**Returns:** BOOLEAN
**Purpose:** Check if current user is an admin
**Usage:** `WHERE public.is_admin()`

### `public.get_client_id()`
**Returns:** UUID
**Purpose:** Get client ID for current authenticated user
**Usage:** `WHERE client_id = public.get_client_id()`

### `public.get_performer_id()`
**Returns:** UUID
**Purpose:** Get performer ID for current authenticated user
**Usage:** `WHERE performer_id = public.get_performer_id()`

---

## Detailed Policy Matrix

### 1. services (Public Catalog)

| Operation | Role | Policy Name | Condition |
|-----------|------|-------------|-----------|
| SELECT | anon, authenticated | `services_select_active` | `active = true` |
| SELECT | authenticated | `services_select_admin` | `is_admin()` |
| INSERT | authenticated | `services_insert_admin` | `is_admin()` |
| UPDATE | authenticated | `services_update_admin` | `is_admin()` |
| DELETE | authenticated | `services_delete_admin` | `is_admin()` |

**Business Logic:**
- Public can browse active services
- Admins can manage all services (including inactive)
- Services are catalog data (rarely changed)

---

### 2. performers (Public Directory)

| Operation | Role | Policy Name | Condition |
|-----------|------|-------------|-----------|
| SELECT | anon, authenticated | `performers_select_public` | `is_available = true` |
| SELECT | authenticated | `performers_select_own` | `user_id = auth.uid()` |
| SELECT | authenticated | `performers_select_admin` | `is_admin()` |
| UPDATE | authenticated | `performers_update_own` | `user_id = auth.uid()` (USING + CHECK) |
| UPDATE | authenticated | `performers_update_admin` | `is_admin()` |
| INSERT | authenticated | `performers_insert_admin` | `is_admin()` |

**Business Logic:**
- Public can see available performers for booking
- Performers can manage their own profile (availability, bio, media)
- Admins control performer onboarding (INSERT requires vetting)
- No DELETE (use `is_available = false` instead)

---

### 3. performer_services (Pricing Matrix)

| Operation | Role | Policy Name | Condition |
|-----------|------|-------------|-----------|
| SELECT | anon, authenticated | `performer_services_select_public` | Performer is available |
| SELECT | authenticated | `performer_services_select_own` | `performer_id = get_performer_id()` |
| SELECT | authenticated | `performer_services_select_admin` | `is_admin()` |
| INSERT | authenticated | `performer_services_insert_own` | `performer_id = get_performer_id()` |
| UPDATE | authenticated | `performer_services_update_own` | `performer_id = get_performer_id()` |
| DELETE | authenticated | `performer_services_delete_own` | `performer_id = get_performer_id()` |
| ALL | authenticated | `performer_services_manage_admin` | `is_admin()` |

**Business Logic:**
- Public can see pricing for available performers
- Performers set their own service offerings and custom pricing
- Admins can override pricing

---

### 4. clients (Customer Profiles)

| Operation | Role | Policy Name | Condition |
|-----------|------|-------------|-----------|
| SELECT | authenticated | `clients_select_own` | `user_id = auth.uid()` |
| SELECT | authenticated | `clients_select_admin` | `is_admin()` |
| INSERT | authenticated | `clients_insert_own` | `user_id = auth.uid()` |
| UPDATE | authenticated | `clients_update_own` | `user_id = auth.uid()` (USING + CHECK) |
| UPDATE | authenticated | `clients_update_admin` | `is_admin()` |

**Business Logic:**
- Self-registration: new users can create their client profile
- Clients manage their own contact details
- Admins can view/edit all clients (support, corrections)
- No DELETE (data retention for audit)

---

### 5. bookings (Core Business Data)

| Operation | Role | Policy Name | Condition |
|-----------|------|-------------|-----------|
| SELECT | authenticated | `bookings_select_client` | `client_id = get_client_id()` |
| SELECT | authenticated | `bookings_select_performer` | `performer_id = get_performer_id()` |
| SELECT | authenticated | `bookings_select_admin` | `is_admin()` |
| INSERT | authenticated | `bookings_insert_client` | `client_id = get_client_id()` |
| UPDATE | authenticated | `bookings_update_client` | Client can edit own pending bookings |
| UPDATE | authenticated | `bookings_update_performer` | Performer can respond to assigned bookings |
| UPDATE | authenticated | `bookings_update_admin` | `is_admin()` |
| DELETE | authenticated | `bookings_delete_admin` | `is_admin()` |

**Detailed Conditions:**

#### bookings_update_client
- **USING:** `client_id = get_client_id() AND status = 'pending'`
- **CHECK:** `client_id = get_client_id() AND status IN ('pending', 'cancelled')`
- **Rationale:** Clients can only edit pending bookings, can cancel anytime

#### bookings_update_performer
- **USING:** `performer_id = get_performer_id()`
- **CHECK:** `performer_id = get_performer_id() AND status IN ('pending', 'awaiting_payment', 'awaiting_admin', 'confirmed')`
- **Rationale:** Performers can accept/decline bookings, confirm payment received

**Business Logic:**
- Clients create bookings for themselves
- Performers see and respond to their assigned bookings
- Status workflow enforced by CHECK constraints
- Admins have full control for dispute resolution

---

### 6. availability (Performer Schedules)

| Operation | Role | Policy Name | Condition |
|-----------|------|-------------|-----------|
| SELECT | anon, authenticated | `availability_select_public` | Performer is available |
| SELECT | authenticated | `availability_select_own` | `performer_id = get_performer_id()` |
| SELECT | authenticated | `availability_select_admin` | `is_admin()` |
| INSERT | authenticated | `availability_insert_own` | `performer_id = get_performer_id()` |
| UPDATE | authenticated | `availability_update_own` | `performer_id = get_performer_id()` |
| DELETE | authenticated | `availability_delete_own` | `performer_id = get_performer_id()` |
| ALL | authenticated | `availability_manage_admin` | `is_admin()` |

**Business Logic:**
- Public can see when performers are available (booking UI)
- Performers manage their own schedules
- Admins can help performers fix schedule issues

---

### 7. payments (Financial Records)

| Operation | Role | Policy Name | Condition |
|-----------|------|-------------|-----------|
| SELECT | authenticated | `payments_select_client` | Via booking.client_id |
| SELECT | authenticated | `payments_select_performer` | Via booking.performer_id |
| SELECT | authenticated | `payments_select_admin` | `is_admin()` |
| INSERT | authenticated | `payments_insert_client` | Via booking.client_id |
| UPDATE | authenticated | `payments_update_admin` | `is_admin()` |

**Business Logic:**
- Clients submit payment proofs for their bookings
- Performers see payment status for their bookings (transparency)
- Only admins can verify payments (anti-fraud)
- No DELETE (financial audit trail)

---

### 8. vetting_applications (Client Verification)

| Operation | Role | Policy Name | Condition |
|-----------|------|-------------|-----------|
| SELECT | authenticated | `vetting_select_own` | `client_id = get_client_id()` |
| SELECT | authenticated | `vetting_select_admin` | `is_admin()` |
| INSERT | authenticated | `vetting_insert_client` | `client_id = get_client_id()` |
| UPDATE | authenticated | `vetting_update_admin` | `is_admin()` |

**Business Logic:**
- Clients submit vetting applications (ID check)
- Clients can view their application status
- Only admins can approve/reject (security)
- No DELETE (audit trail of denials)

---

### 9. admins (Privileged Accounts)

| Operation | Role | Policy Name | Condition |
|-----------|------|-------------|-----------|
| SELECT | authenticated | `admins_select_admin` | `is_admin()` |

**Business Logic:**
- Only admins can see who else is an admin
- No INSERT/UPDATE/DELETE via RLS (use service_role via Edge Functions)
- Prevents privilege escalation attacks
- Admin management requires service_role key (highest security)

---

### 10. audit_log (System Audit Trail)

| Operation | Role | Policy Name | Condition |
|-----------|------|-------------|-----------|
| SELECT | authenticated | `audit_log_select_admin` | `is_admin()` |
| INSERT | authenticated | `audit_log_insert_all` | `actor_user_id = auth.uid()` |

**Business Logic:**
- All authenticated users can log their actions
- Only admins can view audit logs
- No UPDATE or DELETE (immutability)
- Append-only for compliance

---

### 11. blacklist (Safety Controls)

| Operation | Role | Policy Name | Condition |
|-----------|------|-------------|-----------|
| SELECT | authenticated | `blacklist_select_admin` | `is_admin()` |
| INSERT | authenticated | `blacklist_insert_admin` | `is_admin()` |
| UPDATE | authenticated | `blacklist_update_admin` | `is_admin()` |

**Business Logic:**
- Admin-only table (safety and privacy)
- Used during vetting to block problematic clients
- No public access (privacy protection)

---

## Security Considerations

### ✅ Secure Patterns

1. **Least Privilege:** Users only access their own data
2. **Admin Checks:** `is_admin()` function centralizes authorization
3. **Immutable Logs:** audit_log is append-only
4. **No Privilege Escalation:** admins table has no INSERT policy
5. **Data Ownership:** Helper functions enforce ownership checks
6. **Public Data:** Only active/available records visible publicly

### ⚠️ Security Warnings

1. **SECURITY DEFINER Functions:** `is_admin()`, `get_client_id()`, `get_performer_id()` run with elevated privileges. Ensure they cannot be exploited.
2. **Booking Status Transitions:** Application logic must enforce valid state machine (pending → awaiting_payment → confirmed). Policies allow transitions but don't enforce sequence.
3. **Payment Verification:** Only admins can mark payments as verified. Ensure admin accounts are secure (2FA, strong passwords).
4. **File Uploads:** `receipt_file_id` and `id_file_id` reference external storage. Ensure storage bucket policies match RLS policies.

---

## Testing RLS Policies

### Test as Anonymous User
```sql
-- Switch to anon role (via Supabase client with no auth)
SELECT * FROM services WHERE active = true; -- Should work
SELECT * FROM bookings; -- Should fail (no anon policy)
```

### Test as Client
```sql
-- Login as test client user
SELECT * FROM bookings WHERE client_id = get_client_id(); -- Should see own bookings
SELECT * FROM bookings WHERE client_id != get_client_id(); -- Should see nothing
INSERT INTO bookings (...) VALUES (...); -- Should work if client_id = get_client_id()
```

### Test as Performer
```sql
-- Login as test performer user
SELECT * FROM bookings WHERE performer_id = get_performer_id(); -- Should work
UPDATE performers SET bio = 'New bio' WHERE user_id = auth.uid(); -- Should work
UPDATE performers SET bio = 'Hack' WHERE user_id != auth.uid(); -- Should fail
```

### Test as Admin
```sql
-- Login as admin user
SELECT * FROM bookings; -- Should see all bookings
UPDATE bookings SET status = 'confirmed' WHERE id = '...'; -- Should work
SELECT * FROM audit_log; -- Should see all logs
```

---

## Maintenance

### Adding New Tables
1. Enable RLS: `ALTER TABLE new_table ENABLE ROW LEVEL SECURITY;`
2. Revoke default grants: `REVOKE ALL ON new_table FROM anon, authenticated;`
3. Grant minimal privileges: `GRANT SELECT ON new_table TO authenticated;`
4. Create policies matching ownership patterns above
5. Add helper functions if needed
6. Update this matrix

### Modifying Policies
1. Test changes in development environment first
2. Use `DROP POLICY IF EXISTS` before `CREATE POLICY` for idempotency
3. Verify with test users from each role
4. Monitor for sudden access denials after deployment

---

**End of Matrix**
