-- Migration: Normalize Phone Numbers
-- Date: November 25, 2025
-- Purpose: Fix inconsistent phone number formats in database to E.164 standard (+254XXXXXXXXX)
-- This ensures WhatsApp links work correctly and data quality is maintained

-- ============================================================================
-- STEP 1: Normalize all existing phone numbers to E.164 format
-- ============================================================================

UPDATE public.profiles
SET phone = CASE
  -- Already in E.164 format (+254XXXXXXXXX)
  WHEN phone ~ '^\+254[17]\d{8}$' THEN phone
  
  -- Has country code but missing + (254XXXXXXXXX → +254XXXXXXXXX)
  WHEN phone ~ '^254[17]\d{8}$' THEN '+' || phone
  
  -- Local format with leading 0 (0712345678 → +254712345678)
  WHEN phone ~ '^0[17]\d{8}$' THEN '+254' || substring(phone from 2)
  
  -- Just 9 digits (712345678 → +254712345678)
  WHEN phone ~ '^[17]\d{8}$' THEN '+254' || phone
  
  -- Invalid format - set to NULL for manual review
  ELSE NULL
END
WHERE phone IS NOT NULL
  AND phone != '';

-- ============================================================================
-- STEP 2: Add constraint to enforce E.164 format for future inserts/updates
-- ============================================================================

-- Drop existing constraint if it exists
ALTER TABLE public.profiles 
DROP CONSTRAINT IF EXISTS phone_format_check;

-- Add new constraint to enforce E.164 format
ALTER TABLE public.profiles 
ADD CONSTRAINT phone_format_check 
CHECK (
  phone IS NULL 
  OR phone = '' 
  OR phone ~ '^\+254[17]\d{8}$'
);

-- ============================================================================
-- STEP 3: Add comment documenting the format
-- ============================================================================

COMMENT ON COLUMN public.profiles.phone IS 
'Kenya mobile phone number in E.164 format: +254XXXXXXXXX (X = 7 or 1 series, 9 digits total). Validated on app side, enforced by check constraint.';

-- ============================================================================
-- VERIFICATION QUERY
-- ============================================================================

-- Run this to check for any invalid phone numbers:
-- SELECT id, email, phone
-- FROM public.profiles
-- WHERE phone IS NOT NULL 
--   AND phone != ''
--   AND phone !~ '^\+254[17]\d{8}$';

-- Expected result: 0 rows (all phone numbers should now be valid)
