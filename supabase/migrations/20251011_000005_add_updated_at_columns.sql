-- Migration: Add updated_at Columns and Triggers
-- Date: 2025-10-11
-- Phase: 3 (MEDIUM PRIORITY)
-- Description: Add updated_at columns and auto-update triggers to all mutable tables
-- Risk: LOW (adds columns with defaults, doesn't modify existing data)
-- Impact: Better audit trail and change tracking

-- ============================================================================
-- NOTE: set_updated_at() function already exists (line 67 in schema)
-- We'll reuse it for new triggers
-- ============================================================================

-- ============================================================================
-- 1. ADD updated_at COLUMNS
-- ============================================================================

-- Clients table
ALTER TABLE public.clients
  ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT now();

-- Services table
ALTER TABLE public.services
  ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT now();

-- Performer services table
ALTER TABLE public.performer_services
  ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT now();

-- Availability table
ALTER TABLE public.availability
  ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT now();

-- Payments table (for admin edits/verification)
ALTER TABLE public.payments
  ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT now();

-- Vetting applications table (for status changes)
ALTER TABLE public.vetting_applications
  ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT now();

-- Blacklist table (for status changes)
ALTER TABLE public.blacklist
  ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT now();

-- ============================================================================
-- 2. CREATE TRIGGERS TO AUTO-UPDATE updated_at
-- ============================================================================

-- Clients table
DROP TRIGGER IF EXISTS clients_set_updated_at ON public.clients;
CREATE TRIGGER clients_set_updated_at
  BEFORE UPDATE ON public.clients
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- Services table
DROP TRIGGER IF EXISTS services_set_updated_at ON public.services;
CREATE TRIGGER services_set_updated_at
  BEFORE UPDATE ON public.services
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- Performer services table
DROP TRIGGER IF EXISTS performer_services_set_updated_at ON public.performer_services;
CREATE TRIGGER performer_services_set_updated_at
  BEFORE UPDATE ON public.performer_services
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- Availability table
DROP TRIGGER IF EXISTS availability_set_updated_at ON public.availability;
CREATE TRIGGER availability_set_updated_at
  BEFORE UPDATE ON public.availability
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- Payments table
DROP TRIGGER IF EXISTS payments_set_updated_at ON public.payments;
CREATE TRIGGER payments_set_updated_at
  BEFORE UPDATE ON public.payments
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- Vetting applications table
DROP TRIGGER IF EXISTS vetting_set_updated_at ON public.vetting_applications;
CREATE TRIGGER vetting_set_updated_at
  BEFORE UPDATE ON public.vetting_applications
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- Blacklist table
DROP TRIGGER IF EXISTS blacklist_set_updated_at ON public.blacklist;
CREATE TRIGGER blacklist_set_updated_at
  BEFORE UPDATE ON public.blacklist
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- User roles table (already has column, just add trigger)
DROP TRIGGER IF EXISTS user_roles_set_updated_at ON public.user_roles;
CREATE TRIGGER user_roles_set_updated_at
  BEFORE UPDATE ON public.user_roles
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

-- ============================================================================
-- 3. ADD COMMENTS
-- ============================================================================

COMMENT ON COLUMN public.clients.updated_at IS 'Automatically updated timestamp when row is modified';
COMMENT ON COLUMN public.services.updated_at IS 'Automatically updated timestamp when row is modified';
COMMENT ON COLUMN public.performer_services.updated_at IS 'Automatically updated timestamp when row is modified';
COMMENT ON COLUMN public.availability.updated_at IS 'Automatically updated timestamp when row is modified';
COMMENT ON COLUMN public.payments.updated_at IS 'Automatically updated timestamp when row is modified (e.g., verification)';
COMMENT ON COLUMN public.vetting_applications.updated_at IS 'Automatically updated timestamp when row is modified (e.g., status change)';
COMMENT ON COLUMN public.blacklist.updated_at IS 'Automatically updated timestamp when row is modified';

-- ============================================================================
-- SUMMARY
-- ============================================================================

-- Tables with updated_at + trigger:
-- ✅ bookings (already existed)
-- ✅ performers (already existed)
-- ✅ user_roles (column existed, trigger added)
-- ✅ clients (added)
-- ✅ services (added)
-- ✅ performer_services (added)
-- ✅ availability (added)
-- ✅ payments (added)
-- ✅ vetting_applications (added)
-- ✅ blacklist (added)

-- Tables WITHOUT updated_at (by design):
-- - admins (immutable role assignment)
-- - audit_log (append-only, immutable)

-- ============================================================================
-- VERIFICATION
-- ============================================================================

/*
-- Test that triggers work:
UPDATE public.clients SET full_name = full_name WHERE id = (SELECT id FROM public.clients LIMIT 1);
SELECT id, full_name, created_at, updated_at FROM public.clients ORDER BY updated_at DESC LIMIT 1;
-- updated_at should be NOW(), created_at should be older

-- List all triggers:
SELECT
  trigger_name,
  event_object_table AS table_name,
  action_timing,
  event_manipulation
FROM information_schema.triggers
WHERE trigger_schema = 'public'
  AND trigger_name LIKE '%updated_at%'
ORDER BY table_name;
*/
