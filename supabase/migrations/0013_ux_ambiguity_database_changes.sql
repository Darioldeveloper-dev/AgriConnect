-- Migration: Add fields for UX ambiguity fixes
-- Date: November 22, 2025
-- Purpose: Add database columns needed for UX improvements

-- ============================================================================
-- 1. ADD is_negotiable TO crops TABLE
-- ============================================================================
-- Allows farmers to mark prices as negotiable
-- Related to: Issue #14 (Price lacks context)

ALTER TABLE public.crops 
ADD COLUMN IF NOT EXISTS is_negotiable boolean NOT NULL DEFAULT false;

COMMENT ON COLUMN public.crops.is_negotiable IS 'Whether price is negotiable with buyer';

-- Index for filtering negotiable crops
CREATE INDEX IF NOT EXISTS idx_crops_negotiable ON public.crops(is_negotiable) WHERE is_negotiable = true;

-- ============================================================================
-- 2. ADD phone_public TO profiles TABLE
-- ============================================================================
-- Control phone number visibility
-- Related to: Issue #3 (Phone format confusion)

ALTER TABLE public.profiles 
ADD COLUMN IF NOT EXISTS phone_public boolean NOT NULL DEFAULT true;

COMMENT ON COLUMN public.profiles.phone_public IS 'Whether phone number is visible to other users';

-- ============================================================================
-- 3. ADD password_reset_token TO auth.users (handled by Supabase Auth)
-- ============================================================================
-- Password reset functionality is built into Supabase Auth
-- No migration needed - will use supabase.auth.resetPasswordForEmail()

-- ============================================================================
-- 4. UPDATE crops.description MAX LENGTH
-- ============================================================================
-- Current: 1000 chars, Update to: 500 chars (matching UI requirement)

ALTER TABLE public.crops 
DROP CONSTRAINT IF EXISTS crops_description_check;

ALTER TABLE public.crops 
ADD CONSTRAINT crops_description_check 
CHECK (char_length(description) <= 500);

COMMENT ON COLUMN public.crops.description IS 'Optional description (max 500 characters)';

-- ============================================================================
-- 5. ADD FUNCTION TO RENEW CROP LISTING
-- ============================================================================
-- Extends expiry date by 30 days
-- Related to: Issue #13 (Crop expiry not visible)

CREATE OR REPLACE FUNCTION public.renew_crop_listing(crop_id_param uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  UPDATE public.crops
  SET 
    expires_at = now() + interval '30 days',
    updated_at = now()
  WHERE id = crop_id_param
    AND farmer_id = auth.uid() -- Only owner can renew
    AND status = 'available';
    
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Cannot renew this listing';
  END IF;
END;
$$;

COMMENT ON FUNCTION public.renew_crop_listing IS 'Renew crop listing for 30 more days (owner only)';

-- ============================================================================
-- 6. ADD FUNCTION TO AUTO-EXPIRE OLD CROPS
-- ============================================================================
-- Scheduled function to mark expired crops

CREATE OR REPLACE FUNCTION public.mark_expired_crops()
RETURNS integer
LANGUAGE plpgsql
AS $$
DECLARE
  rows_affected integer;
BEGIN
  UPDATE public.crops
  SET status = 'expired'
  WHERE status = 'available'
    AND expires_at < now();
    
  GET DIAGNOSTICS rows_affected = ROW_COUNT;
  RETURN rows_affected;
END;
$$;

COMMENT ON FUNCTION public.mark_expired_crops IS 'Mark crops as expired if past expiry date';

-- ============================================================================
-- 7. ADD VIEW FOR EXPIRING SOON CROPS
-- ============================================================================
-- Helper view for crops expiring within 7 days

CREATE OR REPLACE VIEW public.crops_expiring_soon AS
SELECT 
  c.*,
  EXTRACT(DAY FROM (c.expires_at - now())) as days_until_expiry
FROM public.crops c
WHERE c.status = 'available'
  AND c.expires_at > now()
  AND c.expires_at < now() + interval '7 days'
ORDER BY c.expires_at ASC;

COMMENT ON VIEW public.crops_expiring_soon IS 'Crops expiring within 7 days';

-- ============================================================================
-- 8. UPDATE phone VALIDATION TO ALLOW KENYA FORMATS
-- ============================================================================
-- Remove strict validation, will be handled in app layer
-- Phone can now be: +254XXXXXXXXX format

ALTER TABLE public.profiles 
DROP CONSTRAINT IF EXISTS profiles_phone_check;

ALTER TABLE public.profiles 
ADD CONSTRAINT profiles_phone_check 
CHECK (
  phone IS NULL OR 
  (phone ~ '^\+254[17]\d{8}$') -- Kenya: +254 followed by 7xx or 1xx (9 digits)
);

COMMENT ON COLUMN public.profiles.phone IS 'Phone number in format: +254XXXXXXXXX (Kenya mobile)';

-- ============================================================================
-- 9. ADD BULK STATUS UPDATE FUNCTION
-- ============================================================================
-- For bulk operations in "My Listings" screen
-- Related to: Issue #9 (No bulk actions)

CREATE OR REPLACE FUNCTION public.bulk_update_crop_status(
  crop_ids uuid[],
  new_status public.listing_status
)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  rows_affected integer;
BEGIN
  UPDATE public.crops
  SET 
    status = new_status,
    updated_at = now()
  WHERE id = ANY(crop_ids)
    AND farmer_id = auth.uid() -- Only owner can update
    AND status != new_status; -- Only if different
    
  GET DIAGNOSTICS rows_affected = ROW_COUNT;
  RETURN rows_affected;
END;
$$;

COMMENT ON FUNCTION public.bulk_update_crop_status IS 'Update status for multiple crops (owner only)';

-- ============================================================================
-- 10. ADD STATISTICS FUNCTION FOR MY LISTINGS
-- ============================================================================
-- Get stats for farmer dashboard

CREATE OR REPLACE FUNCTION public.get_farmer_stats(farmer_id_param uuid)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  result json;
BEGIN
  -- Only allow viewing own stats
  IF farmer_id_param != auth.uid() THEN
    RAISE EXCEPTION 'Access denied';
  END IF;
  
  SELECT json_build_object(
    'total_listings', COUNT(*),
    'active_listings', COUNT(*) FILTER (WHERE status = 'available'),
    'sold_listings', COUNT(*) FILTER (WHERE status = 'sold'),
    'expired_listings', COUNT(*) FILTER (WHERE status = 'expired'),
    'total_views', COALESCE(SUM(view_count), 0),
    'expiring_soon', COUNT(*) FILTER (WHERE status = 'available' AND expires_at < now() + interval '7 days')
  )
  INTO result
  FROM public.crops
  WHERE farmer_id = farmer_id_param;
  
  RETURN result;
END;
$$;

COMMENT ON FUNCTION public.get_farmer_stats IS 'Get statistics for farmer dashboard';

-- ============================================================================
-- 11. ADD MESSAGE STATUS TRACKING
-- ============================================================================
-- Add sent_at and delivered_at for message status indicators
-- Related to: Issue #12 (Message status indicators)

ALTER TABLE public.messages 
ADD COLUMN IF NOT EXISTS delivered_at timestamptz;

ALTER TABLE public.messages 
ADD COLUMN IF NOT EXISTS read_at timestamptz;

COMMENT ON COLUMN public.messages.delivered_at IS 'When message was delivered to recipient';
COMMENT ON COLUMN public.messages.read_at IS 'When message was read by recipient';

-- Update is_read based on read_at
CREATE OR REPLACE FUNCTION sync_message_read_status()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  IF NEW.read_at IS NOT NULL AND NEW.is_read = false THEN
    NEW.is_read = true;
  ELSIF NEW.is_read = true AND NEW.read_at IS NULL THEN
    NEW.read_at = now();
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_sync_message_read ON public.messages;
CREATE TRIGGER trg_sync_message_read
BEFORE INSERT OR UPDATE ON public.messages
FOR EACH ROW
EXECUTE FUNCTION sync_message_read_status();

-- ============================================================================
-- 12. ADD TYPING INDICATOR TABLE
-- ============================================================================
-- Track who is typing in conversations
-- Related to: Issue #12 (Message status indicators)

CREATE TABLE IF NOT EXISTS public.typing_indicators (
  conversation_id uuid NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (conversation_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_typing_recent ON public.typing_indicators(updated_at DESC);

COMMENT ON TABLE public.typing_indicators IS 'Track who is typing in conversations (auto-expire after 5 seconds)';

-- Function to clean old typing indicators
CREATE OR REPLACE FUNCTION public.clean_old_typing_indicators()
RETURNS integer
LANGUAGE plpgsql
AS $$
DECLARE
  rows_affected integer;
BEGIN
  DELETE FROM public.typing_indicators
  WHERE updated_at < now() - interval '5 seconds';
  
  GET DIAGNOSTICS rows_affected = ROW_COUNT;
  RETURN rows_affected;
END;
$$;

-- ============================================================================
-- 13. VERIFY DATA INTEGRITY
-- ============================================================================

-- Ensure all crops have at least one image in crop_images
-- (This is enforced in app layer, not DB constraint)

-- Update view counts to be non-negative
UPDATE public.crops SET view_count = 0 WHERE view_count < 0;

-- Mark expired crops
SELECT public.mark_expired_crops();

-- ============================================================================
-- GRANTS (Security)
-- ============================================================================

-- Allow authenticated users to call functions
GRANT EXECUTE ON FUNCTION public.renew_crop_listing TO authenticated;
GRANT EXECUTE ON FUNCTION public.bulk_update_crop_status TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_farmer_stats TO authenticated;
GRANT EXECUTE ON FUNCTION public.mark_expired_crops TO authenticated;
GRANT EXECUTE ON FUNCTION public.clean_old_typing_indicators TO authenticated;

-- Allow service role to call all functions
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO service_role;

-- Typing indicators access
GRANT SELECT, INSERT, UPDATE, DELETE ON public.typing_indicators TO authenticated;

-- ============================================================================
-- COMPLETION MESSAGE
-- ============================================================================

DO $$
BEGIN
  RAISE NOTICE '✅ Migration 0013 complete: UX ambiguity fixes';
  RAISE NOTICE '   - Added is_negotiable to crops';
  RAISE NOTICE '   - Added phone_public to profiles';
  RAISE NOTICE '   - Updated description max length to 500';
  RAISE NOTICE '   - Added renew_crop_listing function';
  RAISE NOTICE '   - Added bulk_update_crop_status function';
  RAISE NOTICE '   - Added farmer stats function';
  RAISE NOTICE '   - Added message status tracking (delivered_at, read_at)';
  RAISE NOTICE '   - Added typing_indicators table';
  RAISE NOTICE '   - Added crops_expiring_soon view';
  RAISE NOTICE '   - Updated phone validation';
END $$;
