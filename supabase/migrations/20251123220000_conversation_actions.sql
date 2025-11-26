-- Add conversation management features: archive, delete, block
-- Following global messaging standards (WhatsApp, Messenger, Instagram)

-- Add is_archived column to conversations (user-specific, not visible to other person)
ALTER TABLE conversations
ADD COLUMN is_archived_by_buyer BOOLEAN DEFAULT FALSE,
ADD COLUMN is_archived_by_farmer BOOLEAN DEFAULT FALSE;

-- Add deleted_by columns (soft delete - delete for me only)
ALTER TABLE conversations
ADD COLUMN deleted_by_buyer BOOLEAN DEFAULT FALSE,
ADD COLUMN deleted_by_farmer BOOLEAN DEFAULT FALSE;

-- Create blocked_users table (one-way blocking, no notification to blocked user)
CREATE TABLE IF NOT EXISTS blocked_users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  blocker_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  blocked_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  blocked_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  reason TEXT, -- Optional: 'spam', 'harassment', 'not_interested', etc.
  
  -- Ensure user can't block the same person twice
  UNIQUE(blocker_id, blocked_id),
  
  -- Prevent self-blocking
  CONSTRAINT no_self_block CHECK (blocker_id != blocked_id)
);

-- Index for fast lookups when checking if user is blocked
CREATE INDEX idx_blocked_users_blocker ON blocked_users(blocker_id);
CREATE INDEX idx_blocked_users_blocked ON blocked_users(blocked_id);

-- RLS Policies for blocked_users table
ALTER TABLE blocked_users ENABLE ROW LEVEL SECURITY;

-- Users can view their own blocked list
CREATE POLICY "Users can view who they blocked"
  ON blocked_users FOR SELECT
  USING (auth.uid() = blocker_id);

-- Users can block others
CREATE POLICY "Users can block others"
  ON blocked_users FOR INSERT
  WITH CHECK (auth.uid() = blocker_id);

-- Users can unblock others
CREATE POLICY "Users can unblock others"
  ON blocked_users FOR DELETE
  USING (auth.uid() = blocker_id);

-- Function to check if a user is blocked before sending message
CREATE OR REPLACE FUNCTION check_not_blocked()
RETURNS TRIGGER AS $$
BEGIN
  -- Check if sender is blocked by receiver
  IF EXISTS (
    SELECT 1 FROM blocked_users
    WHERE blocker_id = (
      SELECT CASE 
        WHEN NEW.sender_id = (SELECT buyer_id FROM conversations WHERE id = NEW.conversation_id) 
        THEN (SELECT farmer_id FROM conversations WHERE id = NEW.conversation_id)
        ELSE (SELECT buyer_id FROM conversations WHERE id = NEW.conversation_id)
      END
    )
    AND blocked_id = NEW.sender_id
  ) THEN
    RAISE EXCEPTION 'Cannot send message: You have been blocked by this user';
  END IF;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger to prevent blocked users from sending messages
CREATE TRIGGER prevent_blocked_messages
  BEFORE INSERT ON messages
  FOR EACH ROW
  EXECUTE FUNCTION check_not_blocked();

-- Comment documentation
COMMENT ON TABLE blocked_users IS 'Manages user blocking. When blocked, users cannot send messages. No notification sent to blocked user (global standard).';
COMMENT ON COLUMN conversations.is_archived_by_buyer IS 'Buyer archived conversation (hidden from main list, silent action)';
COMMENT ON COLUMN conversations.is_archived_by_farmer IS 'Farmer archived conversation (hidden from main list, silent action)';
COMMENT ON COLUMN conversations.deleted_by_buyer IS 'Buyer soft-deleted conversation (delete for me only, other person keeps it)';
COMMENT ON COLUMN conversations.deleted_by_farmer IS 'Farmer soft-deleted conversation (delete for me only, other person keeps it)';
