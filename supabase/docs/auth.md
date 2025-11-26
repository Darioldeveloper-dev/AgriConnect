# Authentication (Phase 1)

Use Supabase Auth for email/password.

Client SDK (recommended):
- Sign up: `supabase.auth.signUp({ email, password, options: { data: { full_name, role, avatar_url } } })`
- Sign in: `supabase.auth.signInWithPassword({ email, password })`
- Sign out: `supabase.auth.signOut()`
- Current user: `supabase.auth.getUser()`

REST equivalents (if needed):
- POST `/auth/v1/signup` — body: `{ email, password, data: { full_name, role } }`
- POST `/auth/v1/token?grant_type=password` — body: `{ email, password }`
- POST `/auth/v1/logout` — header: `Authorization: Bearer <JWT>`

Profile bootstrap:
- After sign-up, create a row in `public.profiles` with `id = auth.uid()`. Enforce via app on first launch or use an auth hook.
