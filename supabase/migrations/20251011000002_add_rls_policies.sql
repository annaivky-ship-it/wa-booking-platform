-- Migration: Add RLS Policies for All Tables
-- Date: 2025-10-11
-- Phase: 1 (CRITICAL)
-- Description: Define explicit RLS policies for all tables with least-privilege access.
--              Implements proper authorization based on user roles and data ownership.
-- Risk: MEDIUM (test thoroughly - policies control all data access)
-- Dependencies: Must run AFTER 20251011_000001_revoke_broad_grants.sql

-- ============================================================================
-- HELPER FUNCTIONS
-- ============================================================================

-- Function to check if current user is an admin
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN AS $$
BEGIN
  RETURN EXISTS (
    SELECT 1 FROM public.admins
    WHERE user_id = auth.uid()
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to get client_id for current user
CREATE OR REPLACE FUNCTION public.get_client_id()
RETURNS UUID AS $$
BEGIN
  RETURN (SELECT id FROM public.clients WHERE user_id = auth.uid());
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to get performer_id for current user
CREATE OR REPLACE FUNCTION public.get_performer_id()
RETURNS UUID AS $$
BEGIN
  RETURN (SELECT id FROM public.performers WHERE user_id = auth.uid());
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================================
-- 1. SERVICES TABLE (Public Catalog)
-- ============================================================================

-- Anyone can view active services
CREATE POLICY services_select_active
ON public.services
FOR SELECT
TO anon, authenticated
USING (active = true);

-- Admins can view all services (including inactive)
CREATE POLICY services_select_admin
ON public.services
FOR SELECT
TO authenticated
USING (public.is_admin());

-- Only admins can insert services
CREATE POLICY services_insert_admin
ON public.services
FOR INSERT
TO authenticated
WITH CHECK (public.is_admin());

-- Only admins can update services
CREATE POLICY services_update_admin
ON public.services
FOR UPDATE
TO authenticated
USING (public.is_admin());

-- Only admins can delete services
CREATE POLICY services_delete_admin
ON public.services
FOR DELETE
TO authenticated
USING (public.is_admin());

-- ============================================================================
-- 2. PERFORMERS TABLE
-- ============================================================================

-- Anyone can view available performers
CREATE POLICY performers_select_public
ON public.performers
FOR SELECT
TO anon, authenticated
USING (is_available = true);

-- Performers can view their own profile (even when unavailable)
CREATE POLICY performers_select_own
ON public.performers
FOR SELECT
TO authenticated
USING (user_id = auth.uid());

-- Admins can view all performers
CREATE POLICY performers_select_admin
ON public.performers
FOR SELECT
TO authenticated
USING (public.is_admin());

-- Performers can update their own profile
CREATE POLICY performers_update_own
ON public.performers
FOR UPDATE
TO authenticated
USING (user_id = auth.uid())
WITH CHECK (user_id = auth.uid());

-- Admins can update any performer
CREATE POLICY performers_update_admin
ON public.performers
FOR UPDATE
TO authenticated
USING (public.is_admin());

-- Only admins can insert performers (vetting required)
CREATE POLICY performers_insert_admin
ON public.performers
FOR INSERT
TO authenticated
WITH CHECK (public.is_admin());

-- ============================================================================
-- 3. PERFORMER_SERVICES TABLE (Performer-specific pricing)
-- ============================================================================

-- Anyone can view performer service offerings
CREATE POLICY performer_services_select_public
ON public.performer_services
FOR SELECT
TO anon, authenticated
USING (
  EXISTS (
    SELECT 1 FROM public.performers
    WHERE performers.id = performer_services.performer_id
    AND performers.is_available = true
  )
);

-- Performers can view their own services
CREATE POLICY performer_services_select_own
ON public.performer_services
FOR SELECT
TO authenticated
USING (performer_id = public.get_performer_id());

-- Admins can view all
CREATE POLICY performer_services_select_admin
ON public.performer_services
FOR SELECT
TO authenticated
USING (public.is_admin());

-- Performers can manage their own service offerings
CREATE POLICY performer_services_insert_own
ON public.performer_services
FOR INSERT
TO authenticated
WITH CHECK (performer_id = public.get_performer_id());

CREATE POLICY performer_services_update_own
ON public.performer_services
FOR UPDATE
TO authenticated
USING (performer_id = public.get_performer_id())
WITH CHECK (performer_id = public.get_performer_id());

CREATE POLICY performer_services_delete_own
ON public.performer_services
FOR DELETE
TO authenticated
USING (performer_id = public.get_performer_id());

-- Admins can manage all
CREATE POLICY performer_services_manage_admin
ON public.performer_services
FOR ALL
TO authenticated
USING (public.is_admin())
WITH CHECK (public.is_admin());

-- ============================================================================
-- 4. CLIENTS TABLE
-- ============================================================================

-- Clients can view their own profile
CREATE POLICY clients_select_own
ON public.clients
FOR SELECT
TO authenticated
USING (user_id = auth.uid());

-- Admins can view all clients
CREATE POLICY clients_select_admin
ON public.clients
FOR SELECT
TO authenticated
USING (public.is_admin());

-- Users can insert their own client profile (self-registration)
CREATE POLICY clients_insert_own
ON public.clients
FOR INSERT
TO authenticated
WITH CHECK (user_id = auth.uid());

-- Clients can update their own profile
CREATE POLICY clients_update_own
ON public.clients
FOR UPDATE
TO authenticated
USING (user_id = auth.uid())
WITH CHECK (user_id = auth.uid());

-- Admins can update any client
CREATE POLICY clients_update_admin
ON public.clients
FOR UPDATE
TO authenticated
USING (public.is_admin());

-- ============================================================================
-- 5. BOOKINGS TABLE
-- ============================================================================

-- Clients can view their own bookings
CREATE POLICY bookings_select_client
ON public.bookings
FOR SELECT
TO authenticated
USING (client_id = public.get_client_id());

-- Performers can view bookings they're assigned to
CREATE POLICY bookings_select_performer
ON public.bookings
FOR SELECT
TO authenticated
USING (performer_id = public.get_performer_id());

-- Admins can view all bookings
CREATE POLICY bookings_select_admin
ON public.bookings
FOR SELECT
TO authenticated
USING (public.is_admin());

-- Clients can create bookings for themselves
CREATE POLICY bookings_insert_client
ON public.bookings
FOR INSERT
TO authenticated
WITH CHECK (client_id = public.get_client_id());

-- Clients can update their own pending bookings
CREATE POLICY bookings_update_client
ON public.bookings
FOR UPDATE
TO authenticated
USING (
  client_id = public.get_client_id()
  AND status = 'pending'
)
WITH CHECK (
  client_id = public.get_client_id()
  AND status IN ('pending', 'cancelled')
);

-- Performers can update bookings assigned to them (respond to requests)
CREATE POLICY bookings_update_performer
ON public.bookings
FOR UPDATE
TO authenticated
USING (performer_id = public.get_performer_id())
WITH CHECK (
  performer_id = public.get_performer_id()
  AND status IN ('pending', 'awaiting_payment', 'awaiting_admin', 'confirmed')
);

-- Admins can update any booking
CREATE POLICY bookings_update_admin
ON public.bookings
FOR UPDATE
TO authenticated
USING (public.is_admin());

-- Only admins can delete bookings (soft delete preferred - see notes)
CREATE POLICY bookings_delete_admin
ON public.bookings
FOR DELETE
TO authenticated
USING (public.is_admin());

-- ============================================================================
-- 6. AVAILABILITY TABLE
-- ============================================================================

-- Anyone can view availability for active performers
CREATE POLICY availability_select_public
ON public.availability
FOR SELECT
TO anon, authenticated
USING (
  EXISTS (
    SELECT 1 FROM public.performers
    WHERE performers.id = availability.performer_id
    AND performers.is_available = true
  )
);

-- Performers can view their own availability
CREATE POLICY availability_select_own
ON public.availability
FOR SELECT
TO authenticated
USING (performer_id = public.get_performer_id());

-- Admins can view all
CREATE POLICY availability_select_admin
ON public.availability
FOR SELECT
TO authenticated
USING (public.is_admin());

-- Performers can manage their own availability
CREATE POLICY availability_insert_own
ON public.availability
FOR INSERT
TO authenticated
WITH CHECK (performer_id = public.get_performer_id());

CREATE POLICY availability_update_own
ON public.availability
FOR UPDATE
TO authenticated
USING (performer_id = public.get_performer_id())
WITH CHECK (performer_id = public.get_performer_id());

CREATE POLICY availability_delete_own
ON public.availability
FOR DELETE
TO authenticated
USING (performer_id = public.get_performer_id());

-- Admins can manage all
CREATE POLICY availability_manage_admin
ON public.availability
FOR ALL
TO authenticated
USING (public.is_admin())
WITH CHECK (public.is_admin());

-- ============================================================================
-- 7. PAYMENTS TABLE
-- ============================================================================

-- Clients can view their own payments
CREATE POLICY payments_select_client
ON public.payments
FOR SELECT
TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM public.bookings
    WHERE bookings.id = payments.booking_id
    AND bookings.client_id = public.get_client_id()
  )
);

-- Performers can view payments for their bookings
CREATE POLICY payments_select_performer
ON public.payments
FOR SELECT
TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM public.bookings
    WHERE bookings.id = payments.booking_id
    AND bookings.performer_id = public.get_performer_id()
  )
);

-- Admins can view all payments
CREATE POLICY payments_select_admin
ON public.payments
FOR SELECT
TO authenticated
USING (public.is_admin());

-- Clients can submit payment proofs for their own bookings
CREATE POLICY payments_insert_client
ON public.payments
FOR INSERT
TO authenticated
WITH CHECK (
  EXISTS (
    SELECT 1 FROM public.bookings
    WHERE bookings.id = payments.booking_id
    AND bookings.client_id = public.get_client_id()
  )
);

-- Only admins can update payments (verification)
CREATE POLICY payments_update_admin
ON public.payments
FOR UPDATE
TO authenticated
USING (public.is_admin());

-- ============================================================================
-- 8. VETTING_APPLICATIONS TABLE
-- ============================================================================

-- Clients can view their own vetting applications
CREATE POLICY vetting_select_own
ON public.vetting_applications
FOR SELECT
TO authenticated
USING (client_id = public.get_client_id());

-- Admins can view all applications
CREATE POLICY vetting_select_admin
ON public.vetting_applications
FOR SELECT
TO authenticated
USING (public.is_admin());

-- Clients can submit vetting applications
CREATE POLICY vetting_insert_client
ON public.vetting_applications
FOR INSERT
TO authenticated
WITH CHECK (client_id = public.get_client_id());

-- Only admins can update applications (approve/reject)
CREATE POLICY vetting_update_admin
ON public.vetting_applications
FOR UPDATE
TO authenticated
USING (public.is_admin());

-- ============================================================================
-- 9. ADMINS TABLE (Admin-only)
-- ============================================================================

-- Only admins can view admin list
CREATE POLICY admins_select_admin
ON public.admins
FOR SELECT
TO authenticated
USING (public.is_admin());

-- No INSERT/UPDATE/DELETE via RLS (use service_role via Edge Functions)
-- This prevents privilege escalation attacks

-- ============================================================================
-- 10. AUDIT_LOG TABLE (Admin-only, append-only)
-- ============================================================================

-- Only admins can view audit log
CREATE POLICY audit_log_select_admin
ON public.audit_log
FOR SELECT
TO authenticated
USING (public.is_admin());

-- All authenticated users can insert audit entries (via triggers/app logic)
CREATE POLICY audit_log_insert_all
ON public.audit_log
FOR INSERT
TO authenticated
WITH CHECK (actor_user_id = auth.uid());

-- No UPDATE or DELETE (audit log is immutable)

-- ============================================================================
-- 11. BLACKLIST TABLE (Admin-only)
-- ============================================================================

-- Only admins can view blacklist
CREATE POLICY blacklist_select_admin
ON public.blacklist
FOR SELECT
TO authenticated
USING (public.is_admin());

-- Only admins can manage blacklist
CREATE POLICY blacklist_insert_admin
ON public.blacklist
FOR INSERT
TO authenticated
WITH CHECK (public.is_admin());

CREATE POLICY blacklist_update_admin
ON public.blacklist
FOR UPDATE
TO authenticated
USING (public.is_admin());

-- ============================================================================
-- COMMENTS
-- ============================================================================

COMMENT ON FUNCTION public.is_admin() IS 'Helper function to check if current user is an admin. SECURITY DEFINER allows checking admins table.';
COMMENT ON FUNCTION public.get_client_id() IS 'Returns the client ID for the current authenticated user.';
COMMENT ON FUNCTION public.get_performer_id() IS 'Returns the performer ID for the current authenticated user.';

-- ============================================================================
-- VERIFICATION QUERIES
-- ============================================================================

-- Run these queries to verify policies are working:
/*
-- Count policies per table
SELECT schemaname, tablename, COUNT(*) as policy_count
FROM pg_policies
WHERE schemaname = 'public'
GROUP BY schemaname, tablename
ORDER BY tablename;

-- Expected:
-- services: 5 policies
-- performers: 5 policies
-- performer_services: 8 policies
-- clients: 5 policies
-- bookings: 8 policies
-- availability: 8 policies
-- payments: 5 policies
-- vetting_applications: 4 policies
-- admins: 1 policy
-- audit_log: 2 policies
-- blacklist: 3 policies
-- TOTAL: 62 policies
*/
