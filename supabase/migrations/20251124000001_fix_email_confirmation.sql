-- Fix email confirmation issue
-- This ensures users can log in immediately after registration
-- Matching global marketplace standards (OLX, Jiji, Facebook Marketplace)

-- First, let's make sure the auto_confirm function is working
CREATE OR REPLACE FUNCTION public.auto_confirm_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- Log for debugging
  RAISE NOTICE 'Auto-confirming user: %', NEW.id;
  
  -- Auto-confirm the user's email immediately
  -- Note: confirmed_at is a generated column, only set email_confirmed_at
  UPDATE auth.users
  SET email_confirmed_at = COALESCE(email_confirmed_at, NOW())
  WHERE id = NEW.id;
  
  RAISE NOTICE 'User % confirmed', NEW.id;
  
  RETURN NEW;
END;
$$;

-- Recreate the trigger
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.auto_confirm_user();

-- Also fix any existing unconfirmed users
-- confirmed_at will automatically update since it's a generated column
UPDATE auth.users
SET email_confirmed_at = COALESCE(email_confirmed_at, NOW())
WHERE email_confirmed_at IS NULL
  AND created_at > NOW() - INTERVAL '1 day';  -- Only recent users

-- Log completion
DO $$
DECLARE
  fixed_count INTEGER;
BEGIN
  SELECT COUNT(*) INTO fixed_count
  FROM auth.users
  WHERE email_confirmed_at IS NOT NULL;
  
  RAISE NOTICE 'Email confirmation fix complete. % users confirmed.', fixed_count;
END;
$$;

COMMENT ON FUNCTION public.auto_confirm_user() IS 
  'Auto-confirms user email on signup for immediate login access.
   Matches UX of OLX, Jiji, Facebook Marketplace.
   Email verification still sent for security but does not block access.';
