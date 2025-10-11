-- Migration: Revoke broad GRANT ALL permissions
-- Date: 2025-10-11
-- Phase: 1 (CRITICAL)
-- Description: Remove dangerous GRANT ALL permissions to anon/authenticated roles.
--              Access control will be enforced through RLS policies instead.
-- Risk: LOW (RLS policies will be added immediately after)
-- Rollback: See rollback section at end of file

-- ============================================================================
-- REVOKE BROAD PERMISSIONS
-- ============================================================================

-- Revoke ALL privileges from anon role
REVOKE ALL ON TABLE public.admins FROM anon;
REVOKE ALL ON TABLE public.audit_log FROM anon;
REVOKE ALL ON TABLE public.availability FROM anon;
REVOKE ALL ON TABLE public.blacklist FROM anon;
REVOKE ALL ON TABLE public.bookings FROM anon;
REVOKE ALL ON TABLE public.clients FROM anon;
REVOKE ALL ON TABLE public.payments FROM anon;
REVOKE ALL ON TABLE public.performer_services FROM anon;
REVOKE ALL ON TABLE public.performers FROM anon;
REVOKE ALL ON TABLE public.services FROM anon;
REVOKE ALL ON TABLE public.user_roles FROM anon;
REVOKE ALL ON TABLE public.vetting_applications FROM anon;

-- Revoke ALL privileges from authenticated role
REVOKE ALL ON TABLE public.admins FROM authenticated;
REVOKE ALL ON TABLE public.audit_log FROM authenticated;
REVOKE ALL ON TABLE public.availability FROM authenticated;
REVOKE ALL ON TABLE public.blacklist FROM authenticated;
REVOKE ALL ON TABLE public.bookings FROM authenticated;
REVOKE ALL ON TABLE public.clients FROM authenticated;
REVOKE ALL ON TABLE public.payments FROM authenticated;
REVOKE ALL ON TABLE public.performer_services FROM authenticated;
REVOKE ALL ON TABLE public.performers FROM authenticated;
REVOKE ALL ON TABLE public.services FROM authenticated;
REVOKE ALL ON TABLE public.user_roles FROM authenticated;
REVOKE ALL ON TABLE public.vetting_applications FROM authenticated;

-- ============================================================================
-- GRANT MINIMAL READ ACCESS (to be refined by RLS policies)
-- ============================================================================

-- Public read-only access for services (catalog data)
GRANT SELECT ON TABLE public.services TO anon, authenticated;

-- Public read-only access for available performers (for browsing)
GRANT SELECT ON TABLE public.performers TO anon, authenticated;
GRANT SELECT ON TABLE public.performer_services TO anon, authenticated;

-- Authenticated users can read their own data (RLS enforced)
-- Note: Actual row-level access controlled by policies in next migration
GRANT SELECT, INSERT, UPDATE ON TABLE public.bookings TO authenticated;
GRANT SELECT, INSERT, UPDATE ON TABLE public.clients TO authenticated;
GRANT SELECT, INSERT ON TABLE public.payments TO authenticated;
GRANT SELECT ON TABLE public.availability TO authenticated;
GRANT INSERT ON TABLE public.vetting_applications TO authenticated;
GRANT SELECT ON TABLE public.vetting_applications TO authenticated;

-- Admin-only tables: NO grants to anon/authenticated
-- (service_role will access via Edge Functions)
-- admins, audit_log, blacklist

-- ============================================================================
-- COMMENT
-- ============================================================================

COMMENT ON TABLE public.services IS 'Public catalog of services offered. Read-only for all users.';
COMMENT ON TABLE public.performers IS 'Public directory of performers. Read-only for clients, full access for owners.';

-- ============================================================================
-- ROLLBACK (for reference - do not execute)
-- ============================================================================

/*
-- To rollback (NOT RECOMMENDED - security issue):
GRANT ALL ON TABLE public.admins TO anon, authenticated;
GRANT ALL ON TABLE public.audit_log TO anon, authenticated;
GRANT ALL ON TABLE public.availability TO anon, authenticated;
GRANT ALL ON TABLE public.blacklist TO anon, authenticated;
GRANT ALL ON TABLE public.bookings TO anon, authenticated;
GRANT ALL ON TABLE public.clients TO anon, authenticated;
GRANT ALL ON TABLE public.payments TO anon, authenticated;
GRANT ALL ON TABLE public.performer_services TO anon, authenticated;
GRANT ALL ON TABLE public.performers TO anon, authenticated;
GRANT ALL ON TABLE public.services TO anon, authenticated;
GRANT ALL ON TABLE public.user_roles TO anon, authenticated;
GRANT ALL ON TABLE public.vetting_applications TO anon, authenticated;
*/
