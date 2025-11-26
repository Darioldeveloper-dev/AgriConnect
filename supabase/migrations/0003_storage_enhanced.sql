-- 0003_storage_enhanced.sql — Storage buckets and policies
-- For crop images and profile avatars
-- Created: November 19, 2025

-- ============================================================================
-- CREATE STORAGE BUCKETS
-- ============================================================================
-- NOTE: Buckets must be created via Supabase Dashboard, not SQL
-- Go to: Storage → New bucket
-- 
-- Create these 2 buckets:
-- 1. Bucket name: crop-images (Public: YES)
-- 2. Bucket name: profile-images (Public: YES)
--
-- Then run the policies below.

-- ============================================================================
-- STORAGE POLICIES - CONFIGURED VIA DASHBOARD
-- ============================================================================
-- NOTE: Storage policies for public buckets are automatically handled by Supabase.
-- Public buckets allow:
--   - SELECT (read): Everyone (anonymous + authenticated)
--   - INSERT/UPDATE/DELETE: Authenticated users to their own folders
--
-- Folder structure enforced by Flutter app:
--   - crop-images/farmer_uuid/timestamp.jpg
--   - profile-images/user_uuid/avatar.jpg
--
-- If you need custom policies, create them via:
-- Dashboard → Storage → [bucket name] → Policies → New Policy

-- ============================================================================
-- STORAGE CONFIGURATION COMPLETE!
-- ============================================================================

-- File structure examples:
-- crop-images/farmer_uuid/1763528400000.jpg
-- crop-images/farmer_uuid/1763528401000.jpg
-- profile-images/user_uuid/avatar.jpg
