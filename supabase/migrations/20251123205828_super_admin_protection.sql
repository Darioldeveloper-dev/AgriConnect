-- 0020_super_admin_protection.sql
-- Protect super admin (kipschir970@gmail.com) from role changes
-- Created: November 23, 2025

-- Create function to prevent super admin role changes
CREATE OR REPLACE FUNCTION public.protect_super_admin()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  -- Prevent role changes for super admin
  IF OLD.email = 'kipschir970@gmail.com' AND NEW.role != OLD.role THEN
    RAISE EXCEPTION 'Cannot change role of super admin';
  END IF;
  
  -- Prevent email changes for super admin
  IF OLD.email = 'kipschir970@gmail.com' AND NEW.email != OLD.email THEN
    RAISE EXCEPTION 'Cannot change email of super admin';
  END IF;
  
  RETURN NEW;
END;
$$;

-- Create trigger to protect super admin
DROP TRIGGER IF EXISTS protect_super_admin_trigger ON public.profiles;
CREATE TRIGGER protect_super_admin_trigger
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.protect_super_admin();

COMMENT ON FUNCTION public.protect_super_admin IS 'Prevents role/email changes for super admin (kipschir970@gmail.com)';
COMMENT ON TRIGGER protect_super_admin_trigger ON public.profiles IS 'Protects super admin from accidental role changes';

-- Ensure super admin exists and has admin role
UPDATE public.profiles 
SET role = 'admin' 
WHERE email = 'kipschir970@gmail.com' AND role != 'admin';

-- Log
DO $$
BEGIN
  RAISE NOTICE 'Super admin protection enabled for kipschir970@gmail.com';
END $$;
