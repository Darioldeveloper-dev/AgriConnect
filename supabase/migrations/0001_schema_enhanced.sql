-- 0001_schema_enhanced_safe.sql — SAFE version (can run multiple times)
-- County-based location system (NO GPS/Maps needed)
-- Created: November 19, 2025

-- Extensions
create extension if not exists pgcrypto;

-- Enums (safe - only create if not exists)
DO $$ BEGIN
    CREATE TYPE public.user_role AS ENUM ('farmer','buyer');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
    CREATE TYPE public.crop_category AS ENUM (
      'vegetables','fruits','grains','legumes','dairy','livestock','poultry','herbs'
    );
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
    CREATE TYPE public.unit_type AS ENUM ('kg','bag_90kg','bag_50kg','crate','bunch','piece','liter','dozen');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
    CREATE TYPE public.listing_status AS ENUM ('available','sold','expired');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

-- Updated_at helper
create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end
$$;

-- Drop existing tables (to recreate them properly)
drop table if exists public.saved_crops cascade;
drop table if exists public.messages cascade;
drop table if exists public.conversations cascade;
drop table if exists public.crop_images cascade;
drop table if exists public.crops cascade;
drop table if exists public.profiles cascade;

-- ============================================================================
-- PROFILES TABLE (Users)
-- ============================================================================
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null unique,
  name text not null
    check (char_length(btrim(name)) between 2 and 50)
    check (name ~ '^[[:alpha:][:space:]''-]+$'),
  role public.user_role not null,
  phone text,
  bio text check (char_length(bio) <= 500),
  avatar_url text,
  location_county text,
  location_subcounty text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index idx_profiles_role on public.profiles(role);
create index idx_profiles_county on public.profiles(location_county);

create trigger trg_profiles_updated_at
before update on public.profiles
for each row execute procedure public.set_updated_at();

comment on table public.profiles is 'User profiles (farmers and buyers)';
comment on column public.profiles.location_county is '47 Kenya counties (dropdown selection)';
comment on column public.profiles.location_subcounty is 'Optional sub-county for precision';

-- ============================================================================
-- CROPS TABLE (Listings)
-- ============================================================================
create table public.crops (
  id uuid primary key default gen_random_uuid(),
  farmer_id uuid not null references public.profiles(id) on delete cascade,
  crop_name text not null check (char_length(trim(crop_name)) between 3 and 100),
  category public.crop_category not null,
  price numeric(10,2) not null check (price > 0 and price <= 1000000),
  unit public.unit_type not null default 'kg',
  quantity_available integer not null check (quantity_available >= 0),
  description text check (char_length(description) <= 1000),
  location_county text not null,
  location_subcounty text,
  status public.listing_status not null default 'available',
  view_count integer not null default 0 check (view_count >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  expires_at timestamptz not null default (now() + interval '30 days')
);

create index idx_crops_farmer on public.crops(farmer_id);
create index idx_crops_status on public.crops(status);
create index idx_crops_category on public.crops(category);
create index idx_crops_county on public.crops(location_county);
create index idx_crops_created_at on public.crops(created_at desc);

create trigger trg_crops_updated_at
before update on public.crops
for each row execute procedure public.set_updated_at();

comment on table public.crops is 'Crop listings from farmers';
comment on column public.crops.location_county is 'County (47 Kenya counties)';
comment on column public.crops.location_subcounty is 'Optional sub-county';
comment on column public.crops.expires_at is 'Auto-expires after 30 days';

-- ============================================================================
-- CROP_IMAGES TABLE (Multi-image support)
-- ============================================================================
create table public.crop_images (
  id uuid primary key default gen_random_uuid(),
  crop_id uuid not null references public.crops(id) on delete cascade,
  image_url text not null,
  display_order integer not null default 0,
  created_at timestamptz not null default now()
);

create index idx_crop_images_crop on public.crop_images(crop_id);
create unique index idx_crop_images_order on public.crop_images(crop_id, display_order);

comment on table public.crop_images is 'Multiple images per crop (1-5 images)';
comment on column public.crop_images.display_order is 'Order of images (0 = primary)';

-- ============================================================================
-- CONVERSATIONS TABLE (Chat threads)
-- ============================================================================
create table public.conversations (
  id uuid primary key default gen_random_uuid(),
  buyer_id uuid not null references public.profiles(id) on delete cascade,
  farmer_id uuid not null references public.profiles(id) on delete cascade,
  crop_id uuid references public.crops(id) on delete set null,
  last_message_preview text,
  last_message_at timestamptz,
  last_sender_id uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  constraint different_users check (buyer_id != farmer_id)
);

create unique index idx_conversations_unique on public.conversations(buyer_id, farmer_id, crop_id);
create index idx_conversations_buyer on public.conversations(buyer_id);
create index idx_conversations_farmer on public.conversations(farmer_id);
create index idx_conversations_last_message on public.conversations(last_message_at desc nulls last);

comment on table public.conversations is 'Chat threads between buyers and farmers';

-- ============================================================================
-- MESSAGES TABLE (Chat messages)
-- ============================================================================
create table public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  message_text text not null check (char_length(trim(message_text)) between 1 and 1000),
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create index idx_messages_conversation on public.messages(conversation_id, created_at);
create index idx_messages_unread on public.messages(conversation_id, is_read) where is_read = false;

comment on table public.messages is 'Individual chat messages';

-- ============================================================================
-- SAVED_CROPS TABLE (Favorites)
-- ============================================================================
create table public.saved_crops (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  crop_id uuid not null references public.crops(id) on delete cascade,
  created_at timestamptz not null default now()
);

create unique index idx_saved_crops_unique on public.saved_crops(user_id, crop_id);
create index idx_saved_crops_user on public.saved_crops(user_id);

comment on table public.saved_crops is 'Bookmarked/favorited crops';

-- ============================================================================
-- TRIGGERS FOR CONVERSATION UPDATES
-- ============================================================================

-- Update conversation when new message is sent
create or replace function update_conversation_on_message()
returns trigger language plpgsql as $$
begin
  update public.conversations
  set
    last_message_preview = left(new.message_text, 100),
    last_message_at = new.created_at,
    last_sender_id = new.sender_id
  where id = new.conversation_id;
  return new;
end;
$$;

drop trigger if exists trg_update_conversation_on_message on public.messages;
create trigger trg_update_conversation_on_message
after insert on public.messages
for each row execute procedure update_conversation_on_message();

-- ============================================================================
-- FUNCTIONS
-- ============================================================================

-- Increment crop view count
create or replace function increment_crop_view(crop_uuid uuid)
returns void language plpgsql as $$
begin
  update public.crops
  set view_count = view_count + 1
  where id = crop_uuid;
end;
$$;

comment on function increment_crop_view is 'Increment view count when crop detail is viewed';

-- Get crops by county (for filtering)
create or replace function crops_in_county(county_name text)
returns setof public.crops language plpgsql as $$
begin
  return query
  select * from public.crops
  where location_county = county_name
    and status = 'available'
  order by created_at desc;
end;
$$;

comment on function crops_in_county is 'Get all available crops in a specific county';

-- ============================================================================
-- KENYA COUNTIES (47 counties) - Insert only if empty
-- ============================================================================
create table if not exists public.kenya_counties (
  id serial primary key,
  county_name text not null unique,
  code text,
  region text
);

-- Delete existing and re-insert to ensure we have all 47
delete from public.kenya_counties;

insert into public.kenya_counties (county_name, code, region) values
  ('Baringo', '30', 'Rift Valley'),
  ('Bomet', '36', 'Rift Valley'),
  ('Bungoma', '39', 'Western'),
  ('Busia', '40', 'Western'),
  ('Elgeyo-Marakwet', '28', 'Rift Valley'),
  ('Embu', '14', 'Eastern'),
  ('Garissa', '07', 'North Eastern'),
  ('Homa Bay', '43', 'Nyanza'),
  ('Isiolo', '11', 'Eastern'),
  ('Kajiado', '34', 'Rift Valley'),
  ('Kakamega', '37', 'Western'),
  ('Kericho', '35', 'Rift Valley'),
  ('Kiambu', '22', 'Central'),
  ('Kilifi', '03', 'Coast'),
  ('Kirinyaga', '20', 'Central'),
  ('Kisii', '45', 'Nyanza'),
  ('Kisumu', '42', 'Nyanza'),
  ('Kitui', '15', 'Eastern'),
  ('Kwale', '02', 'Coast'),
  ('Laikipia', '31', 'Rift Valley'),
  ('Lamu', '05', 'Coast'),
  ('Machakos', '16', 'Eastern'),
  ('Makueni', '17', 'Eastern'),
  ('Mandera', '09', 'North Eastern'),
  ('Marsabit', '10', 'Eastern'),
  ('Meru', '12', 'Eastern'),
  ('Migori', '44', 'Nyanza'),
  ('Mombasa', '01', 'Coast'),
  ('Murang''a', '21', 'Central'),
  ('Nairobi', '47', 'Nairobi'),
  ('Nakuru', '32', 'Rift Valley'),
  ('Nandi', '29', 'Rift Valley'),
  ('Narok', '33', 'Rift Valley'),
  ('Nyamira', '46', 'Nyanza'),
  ('Nyandarua', '18', 'Central'),
  ('Nyeri', '19', 'Central'),
  ('Samburu', '25', 'Rift Valley'),
  ('Siaya', '41', 'Nyanza'),
  ('Taita-Taveta', '06', 'Coast'),
  ('Tana River', '04', 'Coast'),
  ('Tharaka-Nithi', '13', 'Eastern'),
  ('Trans-Nzoia', '26', 'Rift Valley'),
  ('Turkana', '23', 'Rift Valley'),
  ('Uasin Gishu', '27', 'Rift Valley'),
  ('Vihiga', '38', 'Western'),
  ('Wajir', '08', 'North Eastern'),
  ('West Pokot', '24', 'Rift Valley');

comment on table public.kenya_counties is '47 Kenya counties for dropdown validation';

-- ============================================================================
-- REALTIME CONFIGURATION
-- ============================================================================

-- Enable realtime for messages (instant chat delivery)
alter publication supabase_realtime add table public.messages;
alter publication supabase_realtime add table public.conversations;

-- ============================================================================
-- DONE! Schema is ready for Flutter app
-- ============================================================================
