-- 0020_fix_admin_listings_visibility.sql
-- FIX FOR ISSUE #97: Admin Can't See Listings
-- Allows admins to view all listings regardless of status or ownership
-- Created: November 26, 2025

-- ============================================================================
-- DROP OLD RESTRICTIVE POLICY
-- ============================================================================

-- Drop the policy that prevents admins from seeing listings
DROP POLICY IF EXISTS "crops_select_available" ON public.crops;

-- ============================================================================
-- CREATE NEW ADMIN-INCLUSIVE POLICY
-- ============================================================================

-- Everyone can view available crops, farmers see their own, admins see all
CREATE POLICY "crops_select_available_or_admin"
  ON public.crops FOR SELECT
  USING (
    -- Public: View available crops
    status = 'available'
    OR
    -- Farmers: View their own crops (all statuses)
    farmer_id = auth.uid()
    OR
    -- Admins: View all crops (FIX for Issue #97)
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

COMMENT ON POLICY "crops_select_available_or_admin" ON public.crops IS 
'Public sees available crops, farmers see their own crops, admins see all crops for moderation';

-- ============================================================================
-- ALSO FIX ADMIN UPDATE/DELETE PERMISSIONS
-- ============================================================================

-- Allow admins to update any crop (for moderation)
DROP POLICY IF EXISTS "crops_update_own" ON public.crops;

CREATE POLICY "crops_update_own_or_admin"
  ON public.crops FOR UPDATE
  USING (
    -- Farmers can update their own crops
    auth.uid() = farmer_id
    OR
    -- Admins can update any crop for moderation
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

COMMENT ON POLICY "crops_update_own_or_admin" ON public.crops IS 
'Farmers can update their own crops, admins can update any crop';

-- Allow admins to delete any crop (for moderation)
DROP POLICY IF EXISTS "crops_delete_own" ON public.crops;

CREATE POLICY "crops_delete_own_or_admin"
  ON public.crops FOR DELETE
  USING (
    -- Farmers can delete their own crops
    auth.uid() = farmer_id
    OR
    -- Admins can delete any crop for moderation
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

COMMENT ON POLICY "crops_delete_own_or_admin" ON public.crops IS 
'Farmers can delete their own crops, admins can delete any crop';

-- ============================================================================
-- FIX CROP IMAGES POLICIES FOR ADMINS
-- ============================================================================

-- Allow admins to view all crop images
DROP POLICY IF EXISTS "crop_images_select" ON public.crop_images;

CREATE POLICY "crop_images_select_public_or_admin"
  ON public.crop_images FOR SELECT
  USING (
    -- Public: View images of available crops
    EXISTS (
      SELECT 1 FROM public.crops
      WHERE crops.id = crop_images.crop_id
        AND crops.status = 'available'
    )
    OR
    -- Farmers: View images of their own crops
    EXISTS (
      SELECT 1 FROM public.crops
      WHERE crops.id = crop_images.crop_id
        AND crops.farmer_id = auth.uid()
    )
    OR
    -- Admins: View all images
    EXISTS (
      SELECT 1 FROM public.profiles
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

COMMENT ON POLICY "crop_images_select_public_or_admin" ON public.crop_images IS 
'Public sees available crop images, farmers see their own, admins see all';

-- ============================================================================
-- VERIFICATION QUERIES (FOR TESTING)
-- ============================================================================

-- Test: Admin should see all crops
-- SELECT * FROM public.crops; -- Run as admin user

-- Test: Regular user should only see available crops + their own
-- SELECT * FROM public.crops; -- Run as farmer/buyer user

-- Test: Check if user is admin
-- SELECT role FROM public.profiles WHERE id = auth.uid();

-- ============================================================================
-- ADMIN ACCESS RESTORED
-- ============================================================================

DO $$
BEGIN
  RAISE NOTICE '✅ Issue #97 fixed: Admins can now view all listings';
  RAISE NOTICE '✅ Admin moderation permissions added (update/delete any crop)';
  RAISE NOTICE '✅ Admin image visibility granted';
END $$;
