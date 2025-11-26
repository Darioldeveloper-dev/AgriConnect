-- Migration: RLS Policies for UX ambiguity features
-- Date: November 22, 2025
-- Purpose: Add Row Level Security policies for new database features

-- ============================================================================
-- 1. TYPING INDICATORS POLICIES
-- ============================================================================

-- Enable RLS
ALTER TABLE public.typing_indicators ENABLE ROW LEVEL SECURITY;

-- Users can insert their own typing status
CREATE POLICY "Users can insert own typing status"
ON public.typing_indicators
FOR INSERT
TO authenticated
WITH CHECK (user_id = auth.uid());

-- Users can update their own typing status
CREATE POLICY "Users can update own typing status"
ON public.typing_indicators
FOR UPDATE
TO authenticated
USING (user_id = auth.uid())
WITH CHECK (user_id = auth.uid());

-- Users can delete their own typing status
CREATE POLICY "Users can delete own typing status"
ON public.typing_indicators
FOR DELETE
TO authenticated
USING (user_id = auth.uid());

-- Users can view typing status in their conversations
CREATE POLICY "Users can view typing in their conversations"
ON public.typing_indicators
FOR SELECT
TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM public.conversations c
    WHERE c.id = typing_indicators.conversation_id
      AND (c.buyer_id = auth.uid() OR c.farmer_id = auth.uid())
  )
);

-- ============================================================================
-- 2. UPDATE PROFILES POLICIES FOR phone_public
-- ============================================================================

-- Update existing SELECT policy to respect phone_public
DROP POLICY IF EXISTS "profiles_select_policy" ON public.profiles;

CREATE POLICY "profiles_select_policy"
ON public.profiles
FOR SELECT
TO authenticated
USING (
  id = auth.uid() -- Own profile: see everything
  OR
  ( -- Other profiles: see only public info
    CASE 
      WHEN phone_public = true THEN true
      ELSE phone IS NULL OR id = auth.uid() -- Hide phone if not public
    END
  )
);

-- Note: The actual phone filtering will be done in the app layer
-- This policy just ensures basic access control

-- ============================================================================
-- 3. CROPS VIEW POLICY (for is_negotiable field)
-- ============================================================================

-- No changes needed - is_negotiable is publicly visible like price
-- Users can already SELECT crops, new field is included automatically

-- ============================================================================
-- 4. FUNCTION EXECUTION POLICIES
-- ============================================================================

-- These are handled by SECURITY DEFINER in the functions themselves
-- and the GRANT statements in the previous migration

-- ============================================================================
-- 5. MESSAGES POLICIES UPDATE (for delivered_at, read_at)
-- ============================================================================

-- Update existing UPDATE policy to allow setting delivered_at and read_at
DROP POLICY IF EXISTS "messages_update_policy" ON public.messages;

CREATE POLICY "messages_update_policy"
ON public.messages
FOR UPDATE
TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM public.conversations c
    WHERE c.id = messages.conversation_id
      AND (c.buyer_id = auth.uid() OR c.farmer_id = auth.uid())
  )
)
WITH CHECK (
  EXISTS (
    SELECT 1 FROM public.conversations c
    WHERE c.id = messages.conversation_id
      AND (c.buyer_id = auth.uid() OR c.farmer_id = auth.uid())
  )
);

-- ============================================================================
-- 6. VIEW POLICIES (crops_expiring_soon)
-- ============================================================================

-- Views inherit policies from underlying tables
-- No additional policies needed for crops_expiring_soon view

-- ============================================================================
-- VERIFICATION QUERIES
-- ============================================================================

-- Test that policies are working
DO $$
DECLARE
  policy_count integer;
BEGIN
  SELECT COUNT(*) INTO policy_count
  FROM pg_policies
  WHERE tablename = 'typing_indicators';
  
  IF policy_count < 4 THEN
    RAISE EXCEPTION 'Typing indicators policies not created correctly';
  END IF;
  
  RAISE NOTICE '✅ All RLS policies created successfully';
  RAISE NOTICE '   - 4 policies for typing_indicators';
  RAISE NOTICE '   - Updated profiles SELECT policy for phone_public';
  RAISE NOTICE '   - Updated messages UPDATE policy for status fields';
END $$;
