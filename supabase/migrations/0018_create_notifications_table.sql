-- 0018_create_notifications_table.sql
-- Notification system for AgriConnect
-- Created: November 23, 2025
-- Purpose: Enable real-time notifications for messages, views, saves, expiry, admin actions

-- ============================================================================
-- NOTIFICATION TYPE ENUM
-- ============================================================================
DO $$ BEGIN
    CREATE TYPE public.notification_type AS ENUM (
        'message',          -- New message received
        'view',             -- Listing viewed milestone
        'save',             -- Listing saved/bookmarked
        'inquiry',          -- New conversation started
        'expiry_warning',   -- Listing expiring soon
        'expired',          -- Listing has expired
        'sold',             -- Listing marked as sold
        'admin_warning',    -- Admin warning issued
        'admin_suspension', -- Account suspended
        'admin_ban',        -- Account banned
        'admin_listing_removed', -- Listing removed by admin
        'report_outcome',   -- Report was reviewed
        'system'            -- System announcements
    );
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

-- ============================================================================
-- NOTIFICATIONS TABLE
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.notifications (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    notification_type public.notification_type NOT NULL,
    title text NOT NULL CHECK (char_length(trim(title)) BETWEEN 1 AND 200),
    body text NOT NULL CHECK (char_length(trim(body)) BETWEEN 1 AND 500),
    data jsonb DEFAULT '{}'::jsonb,
    action_url text,
    is_read boolean NOT NULL DEFAULT false,
    created_at timestamptz NOT NULL DEFAULT now(),
    read_at timestamptz,
    expires_at timestamptz DEFAULT (now() + interval '7 days'),
    
    -- Constraints
    CONSTRAINT valid_read_at CHECK (read_at IS NULL OR read_at >= created_at),
    CONSTRAINT valid_expires_at CHECK (expires_at IS NULL OR expires_at > created_at)
);

-- ============================================================================
-- INDEXES FOR PERFORMANCE
-- ============================================================================

-- Primary query: Get user's notifications ordered by date
CREATE INDEX idx_notifications_user_created 
    ON public.notifications(user_id, created_at DESC);

-- Query unread notifications
CREATE INDEX idx_notifications_user_unread 
    ON public.notifications(user_id, is_read) 
    WHERE is_read = false;

-- Query by notification type
CREATE INDEX idx_notifications_user_type 
    ON public.notifications(user_id, notification_type);

-- Cleanup expired notifications
CREATE INDEX idx_notifications_expiry 
    ON public.notifications(expires_at) 
    WHERE expires_at IS NOT NULL;

-- Query for deduplication
CREATE INDEX idx_notifications_dedup 
    ON public.notifications(user_id, notification_type, is_read, created_at) 
    WHERE is_read = false;

-- JSONB data index for fast lookups
CREATE INDEX idx_notifications_data_gin 
    ON public.notifications USING gin(data);

-- ============================================================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================================================

-- Enable RLS
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

-- Users can only see their own notifications
CREATE POLICY "notifications_select_own"
    ON public.notifications
    FOR SELECT
    USING (auth.uid() = user_id);

-- Users can update their own notifications (mark as read)
CREATE POLICY "notifications_update_own"
    ON public.notifications
    FOR UPDATE
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- Users can delete their own notifications
CREATE POLICY "notifications_delete_own"
    ON public.notifications
    FOR DELETE
    USING (auth.uid() = user_id);

-- Only system/backend can insert notifications (via service role)
CREATE POLICY "notifications_insert_system"
    ON public.notifications
    FOR INSERT
    TO service_role
    WITH CHECK (true);

-- Authenticated users can insert their own notifications (for testing)
CREATE POLICY "notifications_insert_authenticated"
    ON public.notifications
    FOR INSERT
    TO authenticated
    WITH CHECK (auth.uid() = user_id);

-- ============================================================================
-- FUNCTIONS
-- ============================================================================

-- Function to cleanup expired notifications
CREATE OR REPLACE FUNCTION public.cleanup_expired_notifications()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    deleted_count integer;
    additional_count integer;
BEGIN
    -- Delete notifications that have expired
    DELETE FROM public.notifications
    WHERE expires_at IS NOT NULL 
      AND expires_at < now();
    
    GET DIAGNOSTICS deleted_count = ROW_COUNT;
    
    -- Also delete read notifications older than 24 hours
    DELETE FROM public.notifications
    WHERE is_read = true 
      AND read_at IS NOT NULL 
      AND read_at < now() - interval '24 hours';
    
    GET DIAGNOSTICS additional_count = ROW_COUNT;
    
    RETURN deleted_count + additional_count;
END;
$$;

COMMENT ON FUNCTION public.cleanup_expired_notifications IS 
'Cleanup expired notifications and old read notifications. Returns count of deleted rows.';

-- Function to get unread count for a user
CREATE OR REPLACE FUNCTION public.get_unread_notifications_count(p_user_id uuid)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    unread_count integer;
BEGIN
    SELECT COUNT(*)
    INTO unread_count
    FROM public.notifications
    WHERE user_id = p_user_id
      AND is_read = false
      AND (expires_at IS NULL OR expires_at > now());
    
    RETURN unread_count;
END;
$$;

COMMENT ON FUNCTION public.get_unread_notifications_count IS 
'Get count of unread, non-expired notifications for a user.';

-- Function to mark all notifications as read for a user
CREATE OR REPLACE FUNCTION public.mark_all_notifications_read(p_user_id uuid)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    updated_count integer;
BEGIN
    UPDATE public.notifications
    SET is_read = true,
        read_at = now()
    WHERE user_id = p_user_id
      AND is_read = false;
    
    GET DIAGNOSTICS updated_count = ROW_COUNT;
    
    RETURN updated_count;
END;
$$;

COMMENT ON FUNCTION public.mark_all_notifications_read IS 
'Mark all unread notifications as read for a user. Returns count of updated rows.';

-- Function to create notification with deduplication
CREATE OR REPLACE FUNCTION public.create_notification_smart(
    p_user_id uuid,
    p_type public.notification_type,
    p_title text,
    p_body text,
    p_data jsonb DEFAULT '{}'::jsonb,
    p_action_url text DEFAULT NULL,
    p_expires_at timestamptz DEFAULT NULL
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    v_notification_id uuid;
    v_existing_id uuid;
    v_dedup_window interval := interval '5 minutes';
BEGIN
    -- Check for duplicate notification in last 5 minutes
    -- Only for certain types that can be deduplicated
    IF p_type IN ('message', 'view', 'save') THEN
        SELECT id INTO v_existing_id
        FROM public.notifications
        WHERE user_id = p_user_id
          AND notification_type = p_type
          AND is_read = false
          AND created_at > now() - v_dedup_window
          AND (
              -- For messages: same conversation
              (p_type = 'message' AND (data->>'conversation_id') = (p_data->>'conversation_id'))
              OR
              -- For views/saves: same crop
              (p_type IN ('view', 'save') AND (data->>'crop_id') = (p_data->>'crop_id'))
          )
        ORDER BY created_at DESC
        LIMIT 1;
        
        -- If duplicate found, update the body to show count
        IF v_existing_id IS NOT NULL THEN
            UPDATE public.notifications
            SET body = p_body,
                data = p_data,
                created_at = now()
            WHERE id = v_existing_id;
            
            RETURN v_existing_id;
        END IF;
    END IF;
    
    -- No duplicate found or non-deduplicable type, create new notification
    INSERT INTO public.notifications (
        user_id,
        notification_type,
        title,
        body,
        data,
        action_url,
        expires_at
    ) VALUES (
        p_user_id,
        p_type,
        p_title,
        p_body,
        p_data,
        p_action_url,
        COALESCE(p_expires_at, now() + interval '7 days')
    )
    RETURNING id INTO v_notification_id;
    
    RETURN v_notification_id;
END;
$$;

COMMENT ON FUNCTION public.create_notification_smart IS 
'Create notification with smart deduplication. Returns notification ID.';

-- ============================================================================
-- TRIGGERS
-- ============================================================================

-- Trigger to set read_at timestamp
CREATE OR REPLACE FUNCTION public.set_notification_read_at()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.is_read = true AND OLD.is_read = false THEN
        NEW.read_at := now();
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_notification_read_at ON public.notifications;
CREATE TRIGGER trg_notification_read_at
    BEFORE UPDATE ON public.notifications
    FOR EACH ROW
    EXECUTE FUNCTION public.set_notification_read_at();

-- ============================================================================
-- REALTIME CONFIGURATION
-- ============================================================================

-- Enable realtime for instant notification delivery
ALTER PUBLICATION supabase_realtime ADD TABLE public.notifications;

-- ============================================================================
-- COMMENTS
-- ============================================================================

COMMENT ON TABLE public.notifications IS 
'User notifications for messages, views, saves, expiry warnings, admin actions, and system announcements';

COMMENT ON COLUMN public.notifications.user_id IS 
'User who receives this notification';

COMMENT ON COLUMN public.notifications.notification_type IS 
'Type of notification: message, view, save, inquiry, expiry_warning, expired, sold, admin_*, report_outcome, system';

COMMENT ON COLUMN public.notifications.title IS 
'Notification title (1-200 characters)';

COMMENT ON COLUMN public.notifications.body IS 
'Notification body text (1-500 characters)';

COMMENT ON COLUMN public.notifications.data IS 
'Additional context as JSON (crop_id, conversation_id, message_id, etc.)';

COMMENT ON COLUMN public.notifications.action_url IS 
'Deep link for navigation (e.g., /crop/:id, /chat/:id)';

COMMENT ON COLUMN public.notifications.is_read IS 
'Whether user has read this notification';

COMMENT ON COLUMN public.notifications.read_at IS 
'Timestamp when notification was marked as read';

COMMENT ON COLUMN public.notifications.expires_at IS 
'When to auto-delete notification (default 7 days)';

-- ============================================================================
-- GRANTS
-- ============================================================================

-- Grant permissions to authenticated users
GRANT SELECT, UPDATE, DELETE ON public.notifications TO authenticated;

-- Grant all permissions to service role (for backend operations)
GRANT ALL ON public.notifications TO service_role;

-- Grant usage on the notification_type enum
GRANT USAGE ON TYPE public.notification_type TO authenticated;
GRANT USAGE ON TYPE public.notification_type TO service_role;

-- ============================================================================
-- SAMPLE DATA (FOR TESTING - COMMENT OUT IN PRODUCTION)
-- ============================================================================

-- Uncomment to insert sample notifications for testing
/*
INSERT INTO public.notifications (user_id, notification_type, title, body, data, action_url)
SELECT 
    id as user_id,
    'system'::public.notification_type,
    'Welcome to AgriConnect!',
    'Start browsing crops or list your first item.',
    '{"welcome": true}'::jsonb,
    '/'
FROM public.profiles
LIMIT 1;
*/

-- ============================================================================
-- VERIFICATION QUERIES (RUN AFTER MIGRATION)
-- ============================================================================

-- Check table exists
-- SELECT EXISTS (SELECT FROM pg_tables WHERE schemaname = 'public' AND tablename = 'notifications');

-- Check indexes
-- SELECT indexname FROM pg_indexes WHERE tablename = 'notifications';

-- Check RLS policies
-- SELECT policyname FROM pg_policies WHERE tablename = 'notifications';

-- Check realtime
-- SELECT * FROM pg_publication_tables WHERE pubname = 'supabase_realtime' AND tablename = 'notifications';

-- ============================================================================
-- DONE! Notification table is ready
-- ============================================================================
