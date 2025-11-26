# AgriConnect Supabase — Database Migrations

This folder contains SQL migrations that define the complete database schema, security policies (RLS), storage, and admin system for AgriConnect.

## 📁 Migration Files (20 Active)

### Foundation Migrations (Core System)
- `0001_schema_enhanced.sql` — Core schema: enums, tables (profiles, crops, conversations, messages), triggers
- `0002_policies_enhanced.sql` — Row Level Security (RLS) policies and grants
- `0003_storage_enhanced.sql` — Storage buckets (crop-images, profile-images) with RLS policies

### Profile & Authentication Fixes (0004-0011)
- `0004_fix_profile_policy.sql` — Profile RLS policy refinement
- `0005_fix_profile_policy_anon.sql` — Anonymous role policy for signup
- `0006_fix_profile_insert_trigger.sql` — Profile creation trigger fix
- `0007_final_profile_policy_fix.sql` — Final profile policy optimization
- `0008_disable_email_confirmation.sql` — Email confirmation toggle
- `0009_fix_profile_creation_trigger.sql` — Trigger refinement
- `0010_remove_trigger_fix_rls.sql` — RLS optimization (removed redundant trigger)
- `0011_fix_user_role_to_farmer.sql` — Default role fix (farmer)

### UX & Messaging Enhancements (0013-0014)
- `0013_ux_ambiguity_database_changes.sql` — Added admin_notes, last_seen, typing indicators
- `0014_ux_ambiguity_policies.sql` — Typing indicators RLS policies

### Admin System (0016-0018, 20241124120000)
- `0016_add_admin_role.sql` — Added 'admin' to user_role enum (CRITICAL)
- `0017_create_admin_system.sql` — Created reports, user_actions, admin_settings tables
- `0018_create_notifications_table.sql` — Notifications system with RLS
- `20241124120000_create_admin_settings.sql` — Admin settings refinement

### Featured Listings & Advanced Features (20241124150000, 20251123+)
- `20241124150000_add_is_featured_column.sql` — Added is_featured to crops (marketplace feature)
- `20251123205828_super_admin_protection.sql` — Protect super admin from role changes (security)
- `20251123220000_conversation_actions.sql` — Conversation archiving, pinning, blocking

**Note:** 5 obsolete files removed (Nov 24, 2025):
- `0001_schema_enhanced.old` (old version)
- `0012_fix_storage_policies.sql.applied` (incorrect naming)
- `0018_make_admin_user.sql.applied` (incorrect naming)
- `0019_enable_notifications_realtime.sql.applied` (incorrect naming)
- `0020_super_admin_protection.sql.old` (old version)

## Apply to your Supabase project
Option A — SQL Editor (quick):
1. Open Supabase Dashboard → SQL Editor.
2. Paste and run `0001_schema.sql`, then `0002_policies.sql`, then `0003_storage.sql`, then `0004_functions.sql`.

Option B — Supabase CLI (version >= 1.182):
```bash
# one-time install
# Windows (PowerShell): winget install supabase.supabase

# initialize if needed
supabase init

# place these files under supabase/migrations and push
supabase db push
```

## Expected API surfaces (PostgREST)
- Tables: `/rest/v1/profiles`, `/rest/v1/profile_private`, `/rest/v1/crops`, `/rest/v1/crop_images`, `/rest/v1/saved_crops`, `/rest/v1/conversations`, `/rest/v1/messages`
- Storage: buckets `crop-images` and `profile-images` via Storage API (`/storage/v1/object/...`)
- RPC: `/rest/v1/rpc/nearby_crops`, `/rest/v1/rpc/increment_crop_view`

All data access is governed by RLS in `0002_policies.sql`.
