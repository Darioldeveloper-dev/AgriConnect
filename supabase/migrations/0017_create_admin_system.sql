-- =====================================================
-- ADMIN SYSTEM MIGRATION
-- Create tables and functions for admin functionality
-- Note: Admin role enum added in migration 0014
-- =====================================================

-- 1. Create reports table
CREATE TABLE IF NOT EXISTS public.reports (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    crop_id UUID NOT NULL REFERENCES public.crops(id) ON DELETE CASCADE,
    reporter_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    reason TEXT NOT NULL CHECK (reason IN (
        'Misleading information',
        'Scam or fraud',
        'Already sold',
        'Duplicate listing',
        'Inappropriate content',
        'Other'
    )),
    additional_details TEXT,
    status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'reviewing', 'resolved', 'rejected')),
    admin_notes TEXT,
    reviewed_by UUID REFERENCES public.profiles(id),
    reviewed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. Create user_actions table (for admin actions log)
CREATE TABLE IF NOT EXISTS public.user_actions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    action_type TEXT NOT NULL CHECK (action_type IN (
        'warned',
        'suspended',
        'banned',
        'unbanned',
        'listing_removed',
        'listing_featured',
        'account_deleted'
    )),
    reason TEXT NOT NULL,
    performed_by UUID NOT NULL REFERENCES public.profiles(id),
    expires_at TIMESTAMPTZ, -- For temporary suspensions
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 3. Create admin_settings table
CREATE TABLE IF NOT EXISTS public.admin_settings (
    key TEXT PRIMARY KEY,
    value JSONB NOT NULL,
    description TEXT,
    updated_by UUID REFERENCES public.profiles(id),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 4. Add indexes for performance
CREATE INDEX IF NOT EXISTS idx_reports_status ON public.reports(status);
CREATE INDEX IF NOT EXISTS idx_reports_crop_id ON public.reports(crop_id);
CREATE INDEX IF NOT EXISTS idx_reports_reporter_id ON public.reports(reporter_id);
CREATE INDEX IF NOT EXISTS idx_reports_created_at ON public.reports(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_user_actions_user_id ON public.user_actions(user_id);
CREATE INDEX IF NOT EXISTS idx_user_actions_created_at ON public.user_actions(created_at DESC);

-- 5. Create updated_at trigger for reports
CREATE OR REPLACE FUNCTION update_reports_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER reports_updated_at
    BEFORE UPDATE ON public.reports
    FOR EACH ROW
    EXECUTE FUNCTION update_reports_updated_at();

-- 6. Row Level Security Policies

-- Reports: Users can insert their own reports, admins can view all
ALTER TABLE public.reports ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can create reports"
    ON public.reports FOR INSERT
    TO authenticated
    WITH CHECK (auth.uid() = reporter_id);

CREATE POLICY "Users can view their own reports"
    ON public.reports FOR SELECT
    TO authenticated
    USING (auth.uid() = reporter_id);

CREATE POLICY "Admins can view all reports"
    ON public.reports FOR SELECT
    TO authenticated
    USING (
        EXISTS (
            SELECT 1 FROM public.profiles
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

CREATE POLICY "Admins can update reports"
    ON public.reports FOR UPDATE
    TO authenticated
    USING (
        EXISTS (
            SELECT 1 FROM public.profiles
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

-- User Actions: Only admins can view
ALTER TABLE public.user_actions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Admins can view all user actions"
    ON public.user_actions FOR SELECT
    TO authenticated
    USING (
        EXISTS (
            SELECT 1 FROM public.profiles
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

CREATE POLICY "Admins can insert user actions"
    ON public.user_actions FOR INSERT
    TO authenticated
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM public.profiles
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

-- Admin Settings: Only admins can access
ALTER TABLE public.admin_settings ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Admins can manage settings"
    ON public.admin_settings FOR ALL
    TO authenticated
    USING (
        EXISTS (
            SELECT 1 FROM public.profiles
            WHERE id = auth.uid() AND role = 'admin'
        )
    );

-- 8. Create helper functions

-- Function to check if user is currently suspended/banned
CREATE OR REPLACE FUNCTION is_user_suspended(user_id UUID)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM public.user_actions
        WHERE user_actions.user_id = $1
        AND action_type IN ('suspended', 'banned')
        AND (expires_at IS NULL OR expires_at > NOW())
        AND created_at = (
            SELECT MAX(created_at) FROM public.user_actions ua2
            WHERE ua2.user_id = $1 AND ua2.action_type IN ('suspended', 'banned', 'unbanned')
        )
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to get user status
CREATE OR REPLACE FUNCTION get_user_status(user_id UUID)
RETURNS TEXT AS $$
DECLARE
    latest_action RECORD;
BEGIN
    SELECT action_type, expires_at INTO latest_action
    FROM public.user_actions
    WHERE user_actions.user_id = $1
    AND action_type IN ('suspended', 'banned', 'unbanned')
    ORDER BY created_at DESC
    LIMIT 1;
    
    IF latest_action IS NULL THEN
        RETURN 'active';
    ELSIF latest_action.action_type = 'banned' THEN
        RETURN 'banned';
    ELSIF latest_action.action_type = 'suspended' THEN
        IF latest_action.expires_at IS NULL OR latest_action.expires_at > NOW() THEN
            RETURN 'suspended';
        ELSE
            RETURN 'active';
        END IF;
    ELSE
        RETURN 'active';
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 9. Create view for admin dashboard stats
CREATE OR REPLACE VIEW admin_dashboard_stats AS
SELECT
    (SELECT COUNT(*) FROM public.profiles) as total_users,
    (SELECT COUNT(*) FROM public.profiles WHERE created_at > NOW() - INTERVAL '30 days') as new_users_30d,
    (SELECT COUNT(*) FROM public.crops WHERE status = 'available') as active_listings,
    (SELECT COUNT(*) FROM public.crops WHERE created_at > NOW() - INTERVAL '7 days') as new_listings_7d,
    (SELECT COUNT(*) FROM public.reports WHERE status = 'pending') as pending_reports,
    (SELECT COUNT(*) FROM public.reports WHERE created_at > NOW() - INTERVAL '24 hours') as reports_24h,
    (SELECT COUNT(*) FROM public.user_actions WHERE action_type IN ('suspended', 'banned')) as total_actions;

-- Grant access to admin view
GRANT SELECT ON admin_dashboard_stats TO authenticated;

-- 10. Insert default admin settings
INSERT INTO public.admin_settings (key, value, description) VALUES
    ('max_listing_images', '10', 'Maximum images per listing'),
    ('listing_expiry_days', '30', 'Days until listing expires'),
    ('auto_moderation_enabled', 'false', 'Enable automatic content moderation'),
    ('report_email_notifications', 'true', 'Send email on new reports')
ON CONFLICT (key) DO NOTHING;

COMMENT ON TABLE public.reports IS 'User-generated reports on listings';
COMMENT ON TABLE public.user_actions IS 'Admin actions taken on users (moderation log)';
COMMENT ON TABLE public.admin_settings IS 'Platform-wide settings controlled by admins';
