-- Migration: Add NOT NULL and UNIQUE Constraints
-- Date: 2025-10-11
-- Phase: 2 (HIGH PRIORITY)
-- Description: Add missing NOT NULL and UNIQUE constraints for data integrity
-- Risk: MEDIUM (may fail if existing data violates constraints)
-- Prerequisites: Clean existing NULL/duplicate data first

-- ============================================================================
-- STEP 1: DATA CLEANUP (Run these first, check results)
-- ============================================================================

-- Check for existing NULL values that would violate constraints
DO $$
DECLARE
  null_count INTEGER;
BEGIN
  -- Check clients.email
  SELECT COUNT(*) INTO null_count FROM public.clients WHERE email IS NULL;
  IF null_count > 0 THEN
    RAISE NOTICE 'WARNING: % clients have NULL email', null_count;
  END IF;

  -- Check clients.phone
  SELECT COUNT(*) INTO null_count FROM public.clients WHERE phone IS NULL;
  IF null_count > 0 THEN
    RAISE NOTICE 'WARNING: % clients have NULL phone', null_count;
  END IF;

  -- Check payments.method
  SELECT COUNT(*) INTO null_count FROM public.payments WHERE method IS NULL;
  IF null_count > 0 THEN
    RAISE NOTICE 'WARNING: % payments have NULL method', null_count;
  END IF;

  -- Check payments.amount_cents
  SELECT COUNT(*) INTO null_count FROM public.payments WHERE amount_cents IS NULL;
  IF null_count > 0 THEN
    RAISE NOTICE 'WARNING: % payments have NULL amount_cents', null_count;
  END IF;

  -- Check services.category
  SELECT COUNT(*) INTO null_count FROM public.services WHERE category IS NULL;
  IF null_count > 0 THEN
    RAISE NOTICE 'WARNING: % services have NULL category', null_count;
  END IF;
END $$;

-- ============================================================================
-- STEP 2: SET DEFAULTS FOR EXISTING NULL VALUES
-- ============================================================================

-- Set default payment method for existing NULL values
UPDATE public.payments
SET method = 'bank_transfer'
WHERE method IS NULL;

-- Set default category for services with NULL
UPDATE public.services
SET category = 'uncategorized'
WHERE category IS NULL;

-- Services with NULL base_price should be 0 (free) or a default value
UPDATE public.services
SET base_price = 0
WHERE base_price IS NULL;

-- Note: Cannot auto-fix NULL emails/phones - these require manual data cleanup
-- or business decision (delete orphaned records, contact users, etc.)

-- ============================================================================
-- STEP 3: ADD NOT NULL CONSTRAINTS
-- ============================================================================

-- Payments table: method and amount are critical
ALTER TABLE public.payments
  ALTER COLUMN method SET NOT NULL,
  ALTER COLUMN method SET DEFAULT 'bank_transfer';

ALTER TABLE public.payments
  ALTER COLUMN amount_cents SET NOT NULL;

-- Services table: category and base_price are required
ALTER TABLE public.services
  ALTER COLUMN category SET NOT NULL,
  ALTER COLUMN category SET DEFAULT 'general';

ALTER TABLE public.services
  ALTER COLUMN base_price SET NOT NULL,
  ALTER COLUMN base_price SET DEFAULT 0;

-- Clients table: At least one contact method required
-- Note: Cannot add NOT NULL on both email and phone simultaneously
-- Add CHECK constraint instead (see Step 5)

-- ============================================================================
-- STEP 4: ADD UNIQUE CONSTRAINTS
-- ============================================================================

-- Clients: email must be unique (if provided)
ALTER TABLE public.clients
  ADD CONSTRAINT clients_email_unique UNIQUE (email);

-- Clients: phone must be unique (if provided)
ALTER TABLE public.clients
  ADD CONSTRAINT clients_phone_unique UNIQUE (phone);

-- Performers: one performer per auth user
ALTER TABLE public.performers
  ADD CONSTRAINT performers_user_id_unique UNIQUE (user_id);

-- Performers: stage name must be unique
ALTER TABLE public.performers
  ADD CONSTRAINT performers_stage_name_unique UNIQUE (stage_name);

-- Services: name must be unique
ALTER TABLE public.services
  ADD CONSTRAINT services_name_unique UNIQUE (name);

-- User roles: name must be unique
ALTER TABLE public.user_roles
  ADD CONSTRAINT user_roles_name_unique UNIQUE (name);

-- ============================================================================
-- STEP 5: ADD CHECK CONSTRAINTS
-- ============================================================================

-- Clients: must have at least one contact method
ALTER TABLE public.clients
  ADD CONSTRAINT clients_contact_required CHECK (
    email IS NOT NULL OR phone IS NOT NULL OR whatsapp_number IS NOT NULL
  );

-- Blacklist: must have at least one identifier
ALTER TABLE public.blacklist
  ADD CONSTRAINT blacklist_identifier_required CHECK (
    full_name IS NOT NULL OR email IS NOT NULL OR phone IS NOT NULL
  );

-- Bookings: monetary values must be non-negative
ALTER TABLE public.bookings
  ADD CONSTRAINT bookings_amounts_positive CHECK (
    (total_amount_cents IS NULL OR total_amount_cents >= 0) AND
    (deposit_cents IS NULL OR deposit_cents >= 0) AND
    (referral_cents IS NULL OR referral_cents >= 0)
  );

-- Bookings: deposit cannot exceed total
ALTER TABLE public.bookings
  ADD CONSTRAINT bookings_deposit_lte_total CHECK (
    total_amount_cents IS NULL OR
    deposit_cents IS NULL OR
    deposit_cents <= total_amount_cents
  );

-- Payments: amount must be positive
ALTER TABLE public.payments
  ADD CONSTRAINT payments_amount_positive CHECK (amount_cents > 0);

-- Performer services: custom price must be non-negative
ALTER TABLE public.performer_services
  ADD CONSTRAINT performer_services_price_positive CHECK (
    custom_price IS NULL OR custom_price >= 0
  );

-- Services: unit must be valid
ALTER TABLE public.services
  ADD CONSTRAINT services_unit_valid CHECK (
    unit IS NULL OR unit IN ('hour', 'event', 'day', 'package')
  );

-- ============================================================================
-- STEP 6: ADD COMMENTS
-- ============================================================================

COMMENT ON CONSTRAINT clients_email_unique ON public.clients IS
  'Ensures each email is unique across all clients';

COMMENT ON CONSTRAINT clients_contact_required ON public.clients IS
  'Clients must provide at least one contact method (email, phone, or whatsapp)';

COMMENT ON CONSTRAINT bookings_deposit_lte_total ON public.bookings IS
  'Deposit amount cannot exceed total booking amount';

COMMENT ON CONSTRAINT blacklist_identifier_required ON public.blacklist IS
  'Blacklist entries must have at least one identifier (name, email, or phone)';

-- ============================================================================
-- VERIFICATION QUERIES
-- ============================================================================

/*
-- Verify constraints were added
SELECT
  conname AS constraint_name,
  conrelid::regclass AS table_name,
  contype AS constraint_type,
  pg_get_constraintdef(oid) AS definition
FROM pg_constraint
WHERE connamespace = 'public'::regnamespace
  AND conrelid::regclass::text LIKE '%clients%' OR
      conrelid::regclass::text LIKE '%bookings%' OR
      conrelid::regclass::text LIKE '%payments%'
ORDER BY table_name, constraint_name;
*/

-- ============================================================================
-- ROLLBACK (for reference - may cause data loss)
-- ============================================================================

/*
-- To rollback constraints (if needed):

-- Drop UNIQUE constraints
ALTER TABLE public.clients DROP CONSTRAINT IF EXISTS clients_email_unique;
ALTER TABLE public.clients DROP CONSTRAINT IF EXISTS clients_phone_unique;
ALTER TABLE public.performers DROP CONSTRAINT IF EXISTS performers_user_id_unique;
ALTER TABLE public.performers DROP CONSTRAINT IF EXISTS performers_stage_name_unique;
ALTER TABLE public.services DROP CONSTRAINT IF EXISTS services_name_unique;
ALTER TABLE public.user_roles DROP CONSTRAINT IF EXISTS user_roles_name_unique;

-- Drop CHECK constraints
ALTER TABLE public.clients DROP CONSTRAINT IF EXISTS clients_contact_required;
ALTER TABLE public.blacklist DROP CONSTRAINT IF EXISTS blacklist_identifier_required;
ALTER TABLE public.bookings DROP CONSTRAINT IF EXISTS bookings_amounts_positive;
ALTER TABLE public.bookings DROP CONSTRAINT IF EXISTS bookings_deposit_lte_total;
ALTER TABLE public.payments DROP CONSTRAINT IF EXISTS payments_amount_positive;
ALTER TABLE public.performer_services DROP CONSTRAINT IF EXISTS performer_services_price_positive;
ALTER TABLE public.services DROP CONSTRAINT IF EXISTS services_unit_valid;

-- Remove NOT NULL constraints
ALTER TABLE public.payments ALTER COLUMN method DROP NOT NULL;
ALTER TABLE public.payments ALTER COLUMN amount_cents DROP NOT NULL;
ALTER TABLE public.services ALTER COLUMN category DROP NOT NULL;
ALTER TABLE public.services ALTER COLUMN base_price DROP NOT NULL;
*/
