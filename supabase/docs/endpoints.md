# AgriConnect API (Phase 1)

All endpoints use Supabase PostgREST. Add `apikey` and `Authorization: Bearer <JWT>` headers where required.

## Authentication
- Sign up: Supabase Auth (email/password) via client SDK.
- Login: Supabase Auth (email/password) via client SDK.
- Logout: Supabase Auth signOut via client SDK.
- Current user: Supabase Auth getUser via client SDK.

## Profiles
- GET `/rest/v1/profiles?id=eq.<uuid>` — public profile fields for any user
- POST `/rest/v1/profiles` — create own profile (body must contain `id = auth.uid()`)
- PATCH `/rest/v1/profiles?id=eq.<uuid>` — update own profile

## Profile Private
- GET `/rest/v1/profile_private?user_id=eq.<uuid>` — returns phone only if `is_phone_public = true` or caller is owner
- UPSERT `/rest/v1/profile_private` — owner can create/update own private record

## Crops
- GET `/rest/v1/crops?status=eq.available&select=*,owner:profiles(id,full_name,role,avatar_url)` — public available, not expired listings with owner
- GET `/rest/v1/rpc/nearby_crops?p_lat=<lat>&p_lng=<lng>&p_radius_km=25&p_limit=50` — crops near a location (sorted by distance)
- POST `/rest/v1/crops` — owner creates listing with `owner_id = auth.uid()`
- PATCH `/rest/v1/crops?id=eq.<uuid>` — owner updates own listing
- DELETE `/rest/v1/crops?id=eq.<uuid>` — owner deletes own listing
- POST `/rest/v1/rpc/increment_crop_view` with `{ "p_crop_id": "<uuid>" }` — increment view count

## Saved Crops
- GET `/rest/v1/saved_crops?select=*,crop:crops(*)` — list your saved crops
- POST `/rest/v1/saved_crops` with `{ "user_id": "auth.uid()", "crop_id": "<uuid>" }` — save a crop
- DELETE `/rest/v1/saved_crops?crop_id=eq.<uuid>` — unsave a crop
- GET `/rest/v1/saved_crops?crop_id=eq.<uuid>&select=id&limit=1` — check if saved (exists)

## Crop Images
- GET `/rest/v1/crop_images?crop_id=eq.<uuid>` — images for a crop
- POST `/rest/v1/crop_images` — add metadata after uploading file to Storage

## Conversations
- GET `/rest/v1/conversations?buyer_id=eq.<uid>` — list buyer conversations
- POST `/rest/v1/conversations` — buyer or seller opens chat (if crop provided, `seller_id` must equal crop owner)

## Messages
- GET `/rest/v1/messages?conversation_id=eq.<uuid>&order=created_at.desc` — chat history
- POST `/rest/v1/messages` — send message (`sender_id = auth.uid()`)
- PATCH `/rest/v1/messages?id=eq.<uuid>` — recipient marks read (`is_read=true`)

## Storage (crop-images, profile-images)
- Upload path: `/{user_id}/.../{filename}` (e.g., crops: `/{user_id}/{crop_id}/{file}`)
- Examples:
  - `POST /storage/v1/object/crop-images/<user>/<crop>/<file>`
  - `POST /storage/v1/object/profile-images/<user>/avatar/<file>`

Refer to RLS policies in `migrations/0002_policies.sql` for permissions.
