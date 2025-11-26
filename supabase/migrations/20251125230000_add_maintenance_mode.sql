-- Add maintenance mode to admin_settings
-- This allows admins to put the app in maintenance mode remotely

-- Add maintenance_mode column if it doesn't exist
DO $$ 
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'admin_settings' AND column_name = 'maintenance_mode'
    ) THEN
        ALTER TABLE admin_settings 
        ADD COLUMN maintenance_mode BOOLEAN DEFAULT false;
        
        ALTER TABLE admin_settings 
        ADD COLUMN maintenance_message TEXT DEFAULT 'We are currently performing maintenance. Please check back soon!';
        
        COMMENT ON COLUMN admin_settings.maintenance_mode IS 'When true, only admins can access the app';
        COMMENT ON COLUMN admin_settings.maintenance_message IS 'Message shown to users during maintenance';
    END IF;
END $$;

-- Set default values if table is empty
INSERT INTO admin_settings (maintenance_mode, maintenance_message)
SELECT false, 'We are currently performing maintenance. Please check back soon!'
WHERE NOT EXISTS (SELECT 1 FROM admin_settings);
