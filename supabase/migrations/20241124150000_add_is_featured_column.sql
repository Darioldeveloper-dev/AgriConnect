-- Add is_featured column to crops table for admin moderation
-- This allows admins to feature listings at the top of search results

ALTER TABLE public.crops 
ADD COLUMN IF NOT EXISTS is_featured BOOLEAN NOT NULL DEFAULT false;

-- Create index for featured listings (for faster queries)
CREATE INDEX IF NOT EXISTS idx_crops_is_featured ON public.crops(is_featured);

-- Comment
COMMENT ON COLUMN public.crops.is_featured IS 'Admin flag to feature listings at top of search results';
