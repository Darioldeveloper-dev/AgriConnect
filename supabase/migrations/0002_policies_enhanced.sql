-- 0002_policies_enhanced.sql — Row Level Security (RLS) Policies
-- Secure data access for AgriConnect
-- Created: November 19, 2025

-- ============================================================================
-- ENABLE RLS ON ALL TABLES
-- ============================================================================
alter table public.profiles enable row level security;
alter table public.crops enable row level security;
alter table public.crop_images enable row level security;
alter table public.conversations enable row level security;
alter table public.messages enable row level security;
alter table public.saved_crops enable row level security;

-- ============================================================================
-- PROFILES POLICIES
-- ============================================================================

-- Anyone can view profiles (public information)
create policy "profiles_select_public"
  on public.profiles for select
  using (true);

-- Users can update their own profile
create policy "profiles_update_own"
  on public.profiles for update
  using (auth.uid() = id);

-- Users can insert their own profile (during registration)
create policy "profiles_insert_own"
  on public.profiles for insert
  with check (auth.uid() = id);

comment on policy "profiles_select_public" on public.profiles is 'Everyone can view profiles';
comment on policy "profiles_update_own" on public.profiles is 'Users can update their own profile only';

-- ============================================================================
-- CROPS POLICIES
-- ============================================================================

-- Everyone can view available crops
create policy "crops_select_available"
  on public.crops for select
  using (status = 'available' or farmer_id = auth.uid());

-- Only farmers can create crops
create policy "crops_insert_farmers"
  on public.crops for insert
  with check (
    auth.uid() = farmer_id
    and exists (
      select 1 from public.profiles
      where id = auth.uid() and role = 'farmer'
    )
  );

-- Farmers can update their own crops
create policy "crops_update_own"
  on public.crops for update
  using (auth.uid() = farmer_id);

-- Farmers can delete their own crops
create policy "crops_delete_own"
  on public.crops for delete
  using (auth.uid() = farmer_id);

comment on policy "crops_select_available" on public.crops is 'Everyone sees available crops, owners see all their crops';
comment on policy "crops_insert_farmers" on public.crops is 'Only farmers can create listings';

-- ============================================================================
-- CROP_IMAGES POLICIES
-- ============================================================================

-- Everyone can view images of available crops
create policy "crop_images_select"
  on public.crop_images for select
  using (
    exists (
      select 1 from public.crops
      where crops.id = crop_images.crop_id
        and (crops.status = 'available' or crops.farmer_id = auth.uid())
    )
  );

-- Farmers can insert images for their crops
create policy "crop_images_insert_own"
  on public.crop_images for insert
  with check (
    exists (
      select 1 from public.crops
      where crops.id = crop_images.crop_id
        and crops.farmer_id = auth.uid()
    )
  );

-- Farmers can delete images from their crops
create policy "crop_images_delete_own"
  on public.crop_images for delete
  using (
    exists (
      select 1 from public.crops
      where crops.id = crop_images.crop_id
        and crops.farmer_id = auth.uid()
    )
  );

comment on policy "crop_images_select" on public.crop_images is 'View images for available crops';

-- ============================================================================
-- CONVERSATIONS POLICIES
-- ============================================================================

-- Users can view conversations they're part of
create policy "conversations_select_participant"
  on public.conversations for select
  using (auth.uid() = buyer_id or auth.uid() = farmer_id);

-- Users can create conversations where they're a participant
create policy "conversations_insert_participant"
  on public.conversations for insert
  with check (auth.uid() = buyer_id or auth.uid() = farmer_id);

-- Users can update conversations they're part of (for marking read, etc.)
create policy "conversations_update_participant"
  on public.conversations for update
  using (auth.uid() = buyer_id or auth.uid() = farmer_id);

comment on policy "conversations_select_participant" on public.conversations is 'Users see their own conversations only';

-- ============================================================================
-- MESSAGES POLICIES
-- ============================================================================

-- Users can view messages in conversations they're part of
create policy "messages_select_participant"
  on public.messages for select
  using (
    exists (
      select 1 from public.conversations
      where conversations.id = messages.conversation_id
        and (conversations.buyer_id = auth.uid() or conversations.farmer_id = auth.uid())
    )
  );

-- Users can send messages in conversations they're part of
create policy "messages_insert_participant"
  on public.messages for insert
  with check (
    exists (
      select 1 from public.conversations
      where conversations.id = messages.conversation_id
        and (conversations.buyer_id = auth.uid() or conversations.farmer_id = auth.uid())
    )
    and auth.uid() = sender_id
  );

-- Users can update messages they sent (for editing, if needed)
create policy "messages_update_own"
  on public.messages for update
  using (auth.uid() = sender_id);

comment on policy "messages_select_participant" on public.messages is 'Users see messages in their conversations';
comment on policy "messages_insert_participant" on public.messages is 'Users send messages in their conversations';

-- ============================================================================
-- SAVED_CROPS POLICIES
-- ============================================================================

-- Users can view their own saved crops
create policy "saved_crops_select_own"
  on public.saved_crops for select
  using (auth.uid() = user_id);

-- Users can save crops
create policy "saved_crops_insert_own"
  on public.saved_crops for insert
  with check (auth.uid() = user_id);

-- Users can unsave crops
create policy "saved_crops_delete_own"
  on public.saved_crops for delete
  using (auth.uid() = user_id);

comment on policy "saved_crops_select_own" on public.saved_crops is 'Users see their own saved crops';

-- ============================================================================
-- GRANT PERMISSIONS
-- ============================================================================

-- Grant usage to authenticated users
grant usage on schema public to authenticated, anon;

-- Grant table permissions
grant select on public.profiles to authenticated, anon;
grant insert, update on public.profiles to authenticated;

grant select on public.crops to authenticated, anon;
grant insert, update, delete on public.crops to authenticated;

grant select on public.crop_images to authenticated, anon;
grant insert, delete on public.crop_images to authenticated;

grant select, insert, update on public.conversations to authenticated;

grant select, insert, update on public.messages to authenticated;

grant select, insert, delete on public.saved_crops to authenticated;

-- Grant read-only access to Kenya counties
grant select on public.kenya_counties to authenticated, anon;

-- ============================================================================
-- SECURITY IS CONFIGURED!
-- ============================================================================
