-- 0019_fix_critical_role_security.sql
-- FIX FOR ISSUE #29: CRITICAL SECURITY VULNERABILITY
-- Prevents users from elevating their own role to admin
-- Created: November 26, 2025

-- ============================================================================
-- DROP OLD INSECURE POLICY
-- ============================================================================

-- Drop the old policy that allowed users to update their entire profile including role
DROP POLICY IF EXISTS "profiles_update_own" ON public.profiles;

-- ============================================================================
-- CREATE SECURE POLICIES
-- ============================================================================

-- Users can update their own profile EXCEPT the role column
CREATE POLICY "profiles_update_own_non_role"
  ON public.profiles FOR UPDATE
  USING (auth.uid() = id)
  WITH CHECK (
    auth.uid() = id 
    AND (
      -- Ensure role column is not being changed by comparing with existing value
      role = (SELECT role FROM public.profiles WHERE id = auth.uid())
      OR
      -- OR the user making the change is an admin
      EXISTS (
        SELECT 1 FROM public.profiles 
        WHERE id = auth.uid() AND role = 'admin'
      )
    )
  );

COMMENT ON POLICY "profiles_update_own_non_role" ON public.profiles IS 
'Users can update their own profile (name, phone, bio, location, etc.) but NOT their role. Only admins can change roles.';

-- Admins can update any profile including role changes
CREATE POLICY "profiles_update_admin_any"
  ON public.profiles FOR UPDATE
  USING (
    EXISTS (
      SELECT 1 FROM public.profiles 
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

COMMENT ON POLICY "profiles_update_admin_any" ON public.profiles IS 
'Admins can update any user profile including role changes';

-- ============================================================================
-- CREATE SECURE FUNCTION FOR ROLE UPDATES
-- ============================================================================

-- Function to securely update user roles (admin-only)
CREATE OR REPLACE FUNCTION update_user_role(
  target_user_id UUID,
  new_role TEXT,
  change_reason TEXT DEFAULT NULL
)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER -- Runs with database owner privileges
AS $$
DECLARE
  current_user_role TEXT;
  old_role TEXT;
  result JSON;
BEGIN
  -- Get the role of the user making the request
  SELECT role INTO current_user_role
  FROM public.profiles
  WHERE id = auth.uid();

  -- AUTHORIZATION CHECK: Only admins can update roles
  IF current_user_role != 'admin' THEN
    RAISE EXCEPTION 'Permission denied: Only administrators can update user roles'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  -- Validation: Ensure new role is valid
  IF new_role NOT IN ('farmer', 'buyer', 'admin') THEN
    RAISE EXCEPTION 'Invalid role: %. Must be farmer, buyer, or admin', new_role
      USING ERRCODE = 'invalid_parameter_value';
  END IF;

  -- Prevent users from removing the last admin
  IF new_role != 'admin' THEN
    IF (SELECT COUNT(*) FROM public.profiles WHERE role = 'admin') <= 1 THEN
      IF (SELECT role FROM public.profiles WHERE id = target_user_id) = 'admin' THEN
        RAISE EXCEPTION 'Cannot remove the last admin user'
          USING ERRCODE = 'data_exception';
      END IF;
    END IF;
  END IF;

  -- Get old role for audit log
  SELECT role INTO old_role
  FROM public.profiles
  WHERE id = target_user_id;

  -- Update the role
  UPDATE public.profiles
  SET role = new_role,
      updated_at = NOW()
  WHERE id = target_user_id;

  -- Log the role change to audit trail
  BEGIN
    PERFORM log_role_switch(
      p_user_id := target_user_id,
      p_old_role := old_role,
      p_new_role := new_role,
      p_reason := change_reason
    );
  EXCEPTION WHEN OTHERS THEN
    -- Don't fail if audit logging fails, but log the error
    RAISE WARNING 'Failed to create audit log: %', SQLERRM;
  END;

  -- Return success response
  result := json_build_object(
    'success', true,
    'user_id', target_user_id,
    'old_role', old_role,
    'new_role', new_role,
    'changed_by', auth.uid(),
    'changed_at', NOW()
  );

  RETURN result;
END;
$$;

-- Grant execute permission only to authenticated users (admin check is inside function)
GRANT EXECUTE ON FUNCTION update_user_role(UUID, TEXT, TEXT) TO authenticated;

COMMENT ON FUNCTION update_user_role IS 
'Securely update user role with admin authorization check. Only admins can call this function successfully.';

-- ============================================================================
-- CREATE FUNCTION TO CHECK IF USER IS ADMIN (HELPER)
-- ============================================================================

CREATE OR REPLACE FUNCTION is_admin()
RETURNS BOOLEAN
LANGUAGE sql
SECURITY DEFINER
STABLE
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.profiles 
    WHERE id = auth.uid() AND role = 'admin'
  );
$$;

GRANT EXECUTE ON FUNCTION is_admin() TO authenticated;

COMMENT ON FUNCTION is_admin IS 
'Helper function to check if current user is an admin';

-- ============================================================================
-- VERIFICATION QUERIES (FOR TESTING)
-- ============================================================================

-- Test: Regular users should NOT be able to update their own role
-- SELECT * FROM public.profiles WHERE id = auth.uid();
-- UPDATE public.profiles SET role = 'admin' WHERE id = auth.uid(); -- Should fail!

-- Test: Admins should be able to update any role using the secure function
-- SELECT update_user_role('user-uuid-here', 'admin', 'Promoted for good performance');

-- ============================================================================
-- SECURITY HARDENING COMPLETE
-- ============================================================================

-- Log completion
DO $$
BEGIN
  RAISE NOTICE '✅ Security vulnerability #29 fixed: Role updates now require admin privileges';
  RAISE NOTICE '✅ Users can no longer elevate their own roles';
  RAISE NOTICE '✅ Secure function update_user_role() created for admin use only';
END $$;
