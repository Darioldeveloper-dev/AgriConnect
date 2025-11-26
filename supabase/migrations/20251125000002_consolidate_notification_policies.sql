-- Migration: Consolidate Notification RLS Policies
-- Date: November 25, 2025
-- Purpose: Fix conflicting notification policies from multiple migrations
-- This creates a single, authoritative set of notification policies

-- ============================================================================
-- STEP 1: Clean up ALL existing notification policies
-- ============================================================================

-- Drop policies from migration 0018
DROP POLICY IF EXISTS "notifications_select_own" ON public.notifications;
DROP POLICY IF EXISTS "notifications_update_own" ON public.notifications;
DROP POLICY IF EXISTS "notifications_delete_own" ON public.notifications;
DROP POLICY IF EXISTS "notifications_insert_system" ON public.notifications;
DROP POLICY IF EXISTS "notifications_insert_authenticated" ON public.notifications;

-- Drop policies from migration 20251125000001
DROP POLICY IF EXISTS "Users can insert their own notifications" ON public.notifications;
DROP POLICY IF EXISTS "Allow system and admins to create notifications" ON public.notifications;

-- Drop policies from COMPREHENSIVE_FIX (if manually applied)
DROP POLICY IF EXISTS "notifications_insert_policy" ON public.notifications;
DROP POLICY IF EXISTS "notifications_update_policy" ON public.notifications;
DROP POLICY IF EXISTS "notifications_delete_policy" ON public.notifications;
DROP POLICY IF EXISTS "notifications_select_policy" ON public.notifications;

-- ============================================================================
-- STEP 2: Create canonical notification policies
-- ============================================================================

-- SELECT POLICY: Users see their own notifications, admins see all
CREATE POLICY "notifications_select"
    ON public.notifications
    FOR SELECT
    TO authenticated
    USING (
        -- User can see their own notifications
        auth.uid() = user_id
        OR
        -- Admins can see all notifications (for support/debugging)
        EXISTS (
            SELECT 1 FROM public.profiles
            WHERE profiles.id = auth.uid()
            AND profiles.role = 'admin'
        )
    );

-- INSERT POLICY: Users can insert for themselves, admins can insert for anyone
CREATE POLICY "notifications_insert"
    ON public.notifications
    FOR INSERT
    TO authenticated
    WITH CHECK (
        -- User inserting for themselves
        auth.uid() = user_id
        OR
        -- Admin inserting for any user
        EXISTS (
            SELECT 1 FROM public.profiles
            WHERE profiles.id = auth.uid()
            AND profiles.role = 'admin'
        )
    );

-- UPDATE POLICY: Users can update their own, admins can update any
CREATE POLICY "notifications_update"
    ON public.notifications
    FOR UPDATE
    TO authenticated
    USING (
        -- User updating their own
        auth.uid() = user_id
        OR
        -- Admin updating any notification
        EXISTS (
            SELECT 1 FROM public.profiles
            WHERE profiles.id = auth.uid()
            AND profiles.role = 'admin'
        )
    )
    WITH CHECK (
        -- User updating their own
        auth.uid() = user_id
        OR
        -- Admin updating any notification
        EXISTS (
            SELECT 1 FROM public.profiles
            WHERE profiles.id = auth.uid()
            AND profiles.role = 'admin'
        )
    );

-- DELETE POLICY: Users can delete their own, admins can delete any
CREATE POLICY "notifications_delete"
    ON public.notifications
    FOR DELETE
    TO authenticated
    USING (
        -- User deleting their own
        auth.uid() = user_id
        OR
        -- Admin deleting any notification
        EXISTS (
            SELECT 1 FROM public.profiles
            WHERE profiles.id = auth.uid()
            AND profiles.role = 'admin'
        )
    );

-- ============================================================================
-- STEP 3: Add comments for documentation
-- ============================================================================

COMMENT ON POLICY "notifications_select" ON public.notifications IS
'Users can view their own notifications. Admins can view all notifications for support and debugging.';

COMMENT ON POLICY "notifications_insert" ON public.notifications IS
'Users can create notifications for themselves. Admins can create notifications for any user (e.g., when marking listings as sold).';

COMMENT ON POLICY "notifications_update" ON public.notifications IS
'Users can update their own notifications (mark as read). Admins can update any notification.';

COMMENT ON POLICY "notifications_delete" ON public.notifications IS
'Users can delete their own notifications. Admins can delete any notification.';

-- ============================================================================
-- VERIFICATION QUERY
-- ============================================================================

-- Run this to verify the policies are correctly set:
-- SELECT schemaname, tablename, policyname, permissive, roles, cmd, qual, with_check
-- FROM pg_policies
-- WHERE tablename = 'notifications'
-- ORDER BY policyname;

-- Expected results:
-- 4 policies: notifications_select, notifications_insert, notifications_update, notifications_delete
-- All should have roles = {authenticated}
-- All should check for (auth.uid() = user_id) OR (admin role check)
