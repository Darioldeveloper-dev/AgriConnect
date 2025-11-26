-- Drop existing admin_settings table if it exists
DROP TABLE IF EXISTS admin_settings CASCADE;

-- Create admin_settings table
-- Stores platform-wide configuration (single row with id='default')
CREATE TABLE admin_settings (
  id TEXT PRIMARY KEY DEFAULT 'default',
  listing_expiry_days INTEGER NOT NULL DEFAULT 30,
  max_images INTEGER NOT NULL DEFAULT 5,
  enable_scam_reports BOOLEAN NOT NULL DEFAULT true,
  enable_quality_reports BOOLEAN NOT NULL DEFAULT true,
  enable_pricing_reports BOOLEAN NOT NULL DEFAULT true,
  enable_other_reports BOOLEAN NOT NULL DEFAULT true,
  updated_at TIMESTAMPTZ DEFAULT now(),
  updated_by UUID REFERENCES auth.users(id)
);

-- Insert default settings row
INSERT INTO admin_settings (id) VALUES ('default');

-- Enable RLS
ALTER TABLE admin_settings ENABLE ROW LEVEL SECURITY;

-- Admin-only access policy
CREATE POLICY "Only admins can view settings"
  ON admin_settings FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'
    )
  );

CREATE POLICY "Only admins can update settings"
  ON admin_settings FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM profiles
      WHERE profiles.id = auth.uid()
      AND profiles.role = 'admin'
    )
  );

-- Create index for updated_at
CREATE INDEX IF NOT EXISTS idx_admin_settings_updated_at ON admin_settings(updated_at DESC);

-- Add comment
COMMENT ON TABLE admin_settings IS 'Platform-wide admin configuration settings';
