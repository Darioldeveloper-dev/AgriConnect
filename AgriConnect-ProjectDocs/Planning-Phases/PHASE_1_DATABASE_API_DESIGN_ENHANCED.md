# 📋 PHASE 1: DATABASE DESIGN & API CONTRACT (ENHANCED)

**🎯 Status:** Enhanced for Best-in-Class AI-Built App  
**📅 Last Updated:** November 19, 2025  
**🚀 Tech Stack:** Supabase (PostgreSQL + Storage + Realtime) ONLY  

---

## 🌟 PHASE OVERVIEW

**What This Phase Achieves:**

This phase establishes the **complete data foundation** for AgriConnect - the most elegant agricultural marketplace app ever built with AI. We design:

✅ **5 Core Database Tables** - Perfectly normalized, scalable schema  
✅ **Intelligent Relationships** - How data connects seamlessly  
✅ **30+ RESTful API Endpoints** - Clean, predictable API surface  
✅ **Row-Level Security (RLS)** - Enterprise-grade security from day one  
✅ **Real-time Subscriptions** - Live updates with Supabase Realtime  
✅ **Business Rules** - What's allowed, what's validated, what's forbidden  

**Why This Comes First:**

> **"Database design is the foundation. Get this right, and everything else flows. Get this wrong, and you'll rebuild three times."**

Think of building a palace:
- **Phase 1 = Architectural blueprints** ← YOU ARE HERE
- **Phase 2-7 = Construction & decoration**

If we change the blueprint mid-construction → chaos, waste, bugs.  
So we **lock it down NOW** with zero regrets later.

---

## 🎯 SUCCESS CRITERIA

At the end of Phase 1, you can answer:

✅ What data does the app store? **Every field defined**  
✅ Where is each piece of data stored? **Clear table structure**  
✅ How do different data pieces relate? **Foreign keys mapped**  
✅ What can users do with the data? **All operations documented**  
✅ What rules govern the data? **Validation rules clear**  
✅ Is the database secure? **RLS policies in place**  

---

## 🗄️ DATABASE DESIGN

### **Overview: What We're Storing**

AgriConnect tracks:

🧑‍🌾 **People** - Farmers and buyers using the app  
🌾 **Products** - Crops that farmers are selling  
💬 **Communications** - Conversations and messages between users  
❤️ **Preferences** - What crops buyers have saved/favorited  
📷 **Media** - Photos of crops and user profiles  

### **Database Choice: Supabase (PostgreSQL)**

**What it is:**
Supabase is a complete backend platform with:
- **PostgreSQL Database** - Industry-standard RDBMS
- **Auto-generated REST API** - PostgREST endpoints
- **Real-time subscriptions** - WebSocket-based updates
- **Authentication** - Built-in user management
- **Storage** - S3-compatible file storage
- **Row-Level Security** - Database-level access control

**Why Supabase is PERFECT for AgriConnect:**

✅ **Zero backend code needed** - No Express.js, no Node.js servers  
✅ **Free tier is generous** - 500MB database, 1GB storage, 2GB bandwidth  
✅ **Real-time updates built-in** - Messages appear instantly via WebSocket  
✅ **Authentication included** - User login/signup with JWT  
✅ **File storage included** - Crop and profile images  
✅ **SQL-based** - Standard PostgreSQL (easy to learn, powerful)  
✅ **Has Flutter SDK** - `supabase_flutter` package official  
✅ **Security-first** - RLS policies protect data at database level  
✅ **Scalable** - Handles 1 user or 1 million users  

**What PostgreSQL Gives Us:**

- **Tables with rows and columns** - Like Excel, but powerful
- **Relationships (Foreign Keys)** - Link tables together
- **Constraints** - Enforce data rules at DB level
- **Triggers** - Auto-update fields (like `updated_at`)
- **Functions** - Custom SQL functions (like `nearby_crops`)
- **RLS Policies** - "User X can only see/edit their own data"

---

## 📊 TABLE DESIGN

We need **7 main tables** (already created in `supabase/migrations/0001_schema_enhanced.sql`):

**Core Tables (5):**
1. profiles - User accounts
2. crops - Crop listings
3. conversations - Chat threads
4. messages - Chat messages
5. saved_crops - Bookmarked crops

**Enhancement Tables (2):**
6. crop_images - Multiple images per crop (1-5 photos)
7. kenya_counties - 47 Kenya counties reference

### **TABLE 1: profiles** (The People)

**Purpose:** Store information about every user (farmers & buyers)

**Why it exists:**
- Identify users (authentication tied to Supabase Auth)
- Display user profiles with name, photo, bio
- Track user role (farmer vs buyer)
- Store location for distance calculations

**Schema:**

| Column | Type | Required | Description |
|--------|------|----------|-------------|
| `id` | UUID | ✅ | Primary key (matches Supabase auth.users.id) |
| `email` | TEXT | ✅ | User's email (unique, from auth) |
| `name` | TEXT | ✅ | Display name (2-50 chars) |
| `role` | user_role ENUM | ✅ | 'farmer' or 'buyer' |
| `phone` | TEXT | ❌ | Optional contact number |
| `bio` | TEXT | ❌ | User description (max 500 chars) |
| `avatar_url` | TEXT | ❌ | Profile photo URL (from Supabase Storage) |
| `location_county` | TEXT | ❌ | County/region (dropdown selection) |
| `location_subcounty` | TEXT | ❌ | Sub-county (dropdown selection) |
| `created_at` | TIMESTAMPTZ | ✅ | Account creation date |
| `updated_at` | TIMESTAMPTZ | ✅ | Last profile update |

**Business Rules:**

✅ Email must be unique (enforced by auth system)  
✅ Role is required (must be 'farmer' or 'buyer')  
✅ Name minimum 2 characters, maximum 50  
✅ Phone optional but recommended for farmers  
✅ Bio optional, max 500 characters  
✅ Location is dropdown-based (no GPS needed):
   - **47 Counties in Kenya** (Nairobi, Kiambu, Nakuru, etc.)
   - **Sub-counties** for precision
   - Pre-populated dropdown menus
   - No GPS coordinates stored

**Why Each Field Exists:**

- **email** - Login credential, contact method
- **name** - Personalize experience ("Welcome, John!")
- **role** - Determines UI (farmers see "Add Listing", buyers don't)
- **phone** - Direct contact for transactions
- **bio** - Build trust ("20 years organic farming experience")
- **avatar_url** - Profile photo for recognition
- **location_county/subcounty** - Distance filtering (same county = nearby)
- **created_at/updated_at** - Track account age, activity

**Default Values:**

- `role` - Must be explicitly set (no default)
- `avatar_url` - NULL (app shows letter avatar: "J" for John)
- `location` - NULL (can add later)
- `bio` - NULL (empty)

---

### **TABLE 2: crops** (The Products)

**Purpose:** Store every crop listing that farmers post for sale

**Why it exists:**
- Core of the marketplace (buyers browse crops)
- Farmers manage their inventory
- Each listing = potential transaction

**Schema:**

| Column | Type | Required | Description |
|--------|------|----------|-------------|
| `id` | UUID | ✅ | Primary key (auto-generated) |
| `farmer_id` | UUID | ✅ | Foreign key → profiles(id) |
| `crop_name` | TEXT | ✅ | e.g., "Organic Tomatoes" |
| `category` | crop_category ENUM | ✅ | 8 predefined categories |
| `price` | NUMERIC(10,2) | ✅ | Price per unit (e.g., 50.00) |
| `unit` | crop_unit ENUM | ✅ | kg, bag, crate, bunch, etc. |
| `quantity_available` | INTEGER | ✅ | Stock count (can be 0) |
| `description` | TEXT | ❌ | Details (max 1000 chars) |
| `location_county` | TEXT | ✅ | County (same as farmer, but can differ) |
| `location_subcounty` | TEXT | ❌ | Sub-county |
| `status` | crop_status ENUM | ✅ | available, sold, expired |
| `view_count` | INTEGER | ✅ | Analytics (default 0) |
| `created_at` | TIMESTAMPTZ | ✅ | When posted |
| `updated_at` | TIMESTAMPTZ | ✅ | Last edited |
| `expires_at` | TIMESTAMPTZ | ✅ | Auto-expire after 30 days |

**Business Rules:**

✅ `farmer_id` must exist in profiles (and be a farmer)  
✅ Only users with `role='farmer'` can create crops  
✅ Price must be > 0 (no free crops)  
✅ Quantity can be 0 (out of stock, but listing stays)  
✅ Category from predefined list (ensures consistency)  
✅ Status has 3 states: available, sold, expired  
✅ Listings auto-expire after 30 days (prevents stale data)  
✅ Location required (used for filtering "Crops in Kiambu")  

**Predefined Categories (8):**

1. 🥬 **Vegetables** (Tomatoes, Kale, Cabbage, etc.)
2. 🍎 **Fruits** (Mangoes, Bananas, Avocados, etc.)
3. 🌾 **Grains** (Maize, Wheat, Rice, etc.)
4. 🥜 **Legumes** (Beans, Peas, Lentils, etc.)
5. 🥛 **Dairy** (Milk, Cheese, Yogurt, etc.)
6. 🐄 **Livestock** (Cows, Goats, Sheep, etc.)
7. 🐔 **Poultry** (Chickens, Eggs, etc.)
8. 🌿 **Herbs** (Basil, Coriander, Mint, etc.)

**Predefined Units (8):**

- **kg** (kilogram) - Most common
- **bag_90kg** (90kg bag) - Grains
- **bag_50kg** (50kg bag) - Grains
- **crate** (standard crate)
- **bunch** (vegetables like kale)
- **piece** (individual items)
- **liter** (liquids like milk)
- **dozen** (12 pieces, like eggs)

**Why Each Field Exists:**

- **crop_name** - What buyers see ("Organic Tomatoes")
- **category** - Enables filtering ("Show me all Vegetables")
- **price + unit** - Transaction info ("KSH 50 per kg")
- **quantity_available** - Inventory tracking
- **description** - Farmer highlights quality, method, certifications
- **location** - Filtering ("Crops in my county")
- **status** - Hide sold/expired from browse
- **view_count** - Analytics ("124 people viewed this")
- **expires_at** - Auto-cleanup (prevents stale listings)

**Location Filtering (Simplified):**

Instead of GPS coordinates and complex distance calculations:

✅ **Same County** - "Crops in Kiambu County"  
✅ **Same Sub-county** - "Crops in Kiambu Sub-county" (more precise)  
✅ **All Locations** - "Show me everything"  

Users can filter:
- "Show crops in **my county**" (fast, simple)
- "Show crops in **Nakuru County**" (specific region)
- "Show **all crops**" (nationwide)

No GPS, no "5km away" calculations, no map complexity. **Simple dropdown filtering that works everywhere.**

---

### **TABLE 3: crop_images** (Multiple Images Per Crop)

**Purpose:** Store multiple images for each crop listing (1-5 images)

**Why it exists:**
- Modern marketplaces need multiple product photos
- Buyers want to see crops from different angles
- Primary image + additional detail shots
- Better UX than single image

**Schema:**

| Column | Type | Required | Description |
|--------|------|----------|-------------|
| `id` | UUID | ✅ | Primary key |
| `crop_id` | UUID | ✅ | FK → crops(id) |
| `image_url` | TEXT | ✅ | Supabase Storage URL |
| `display_order` | INTEGER | ✅ | 0 = primary, 1-4 = additional |
| `created_at` | TIMESTAMPTZ | ✅ | Upload timestamp |

**Business Rules:**

✅ Each crop can have 1-5 images (enforced in app)  
✅ `display_order` must be unique per crop  
✅ Order 0 = primary image (shown in grid)  
✅ Cascade delete (remove crop → remove all images)  
✅ Images stored in Supabase Storage `crop-images` bucket  

**Why Each Field Exists:**

- **crop_id** - Links images to crop
- **image_url** - Public URL from Supabase Storage
- **display_order** - Controls which image shows first
- **created_at** - Track upload time

**How It Works:**

1. Farmer uploads 3 images for a crop
2. App saves to Supabase Storage
3. Gets back 3 public URLs
4. Creates 3 rows in crop_images (order 0, 1, 2)
5. Crop detail shows carousel of all 3 images

---

### **TABLE 4: conversations** (The Chat Threads)

**Purpose:** Track ongoing chats between buyers and farmers

**Why it exists:**
- Buyers ask questions about crops
- Farmers respond to inquiries
- Messages organized into threads (like WhatsApp chats)

**Schema:**

| Column | Type | Required | Description |
|--------|------|----------|-------------|
| `id` | UUID | ✅ | Primary key |
| `buyer_id` | UUID | ✅ | FK → profiles(id) |
| `farmer_id` | UUID | ✅ | FK → profiles(id) |
| `crop_id` | UUID | ❌ | FK → crops(id), context crop |
| `last_message_preview` | TEXT | ❌ | Cached last message text |
| `last_message_at` | TIMESTAMPTZ | ❌ | When last message sent |
| `last_sender_id` | UUID | ❌ | Who sent last message |
| `created_at` | TIMESTAMPTZ | ✅ | Conversation start date |

**Business Rules:**

✅ One conversation per buyer-farmer-crop combo (unique constraint)  
✅ Buyer and farmer must be different users (can't message yourself)  
✅ Crop ID optional (can be general conversation)  
✅ Conversations never delete (history preserved)  
✅ Last message cached for performance (list loads fast)  

**Why Each Field Exists:**

- **buyer_id + farmer_id** - The two participants
- **crop_id** - Context ("What are you discussing?")
- **last_message_preview** - Show in list ("Is this still available?")
- **last_message_at** - Sort conversations (most recent first)
- **last_sender_id** - Show who messaged last
- **created_at** - Track conversation age

**How It Works:**

1. Buyer clicks "Contact Seller" on a crop
2. App checks: Conversation exists between these users for this crop?
3. If **YES**: Open existing conversation
4. If **NO**: Create new conversation, then open it

---

### **TABLE 4: messages** (The Actual Chat)

**Purpose:** Store individual messages within conversations

**Why it exists:**
- Conversations are containers
- Messages are the content
- Track who said what and when

**Schema:**

| Column | Type | Required | Description |
|--------|------|----------|-------------|
| `id` | UUID | ✅ | Primary key |
| `conversation_id` | UUID | ✅ | FK → conversations(id) |
| `sender_id` | UUID | ✅ | FK → profiles(id) |
| `message_text` | TEXT | ✅ | The message content (1-1000 chars) |
| `is_read` | BOOLEAN | ✅ | Read status (default false) |
| `created_at` | TIMESTAMPTZ | ✅ | When message sent |

**Business Rules:**

✅ Sender must be participant in conversation  
✅ Message text required (1-1000 characters)  
✅ Read status defaults to false  
✅ Messages cannot be deleted (permanent history)  
✅ Messages sorted by created_at (chronological)  

**Why Each Field Exists:**

- **conversation_id** - Groups messages into threads
- **sender_id** - Know who said what
- **message_text** - The content
- **is_read** - Track unread ("3 unread messages")
- **created_at** - Display timestamp, sort order

**Real-time Feature:**

✅ **Supabase Realtime Subscriptions** enabled  
✅ New messages appear **instantly** (like WhatsApp)  
✅ No polling, no refresh button needed  
✅ Battery-efficient WebSocket connection  

---

### **TABLE 6: saved_crops** (The Favorites)

**Purpose:** Track which crops each buyer has saved/favorited

**Why it exists:**
- Buyers bookmark interesting crops
- Return later to contact seller
- Price drop notifications (future feature)

**Schema:**

| Column | Type | Required | Description |
|--------|------|----------|-------------|
| `id` | UUID | ✅ | Primary key |
| `user_id` | UUID | ✅ | FK → profiles(id) |
| `crop_id` | UUID | ✅ | FK → crops(id) |
| `created_at` | TIMESTAMPTZ | ✅ | When saved |

**Business Rules:**

✅ User can only save each crop once (unique constraint)  
✅ Toggle behavior: Save → Unsave → Save  
✅ When crop deleted, save deleted (cascade)  
✅ Saved crops from any status (available, sold, expired)  

**Why Each Field Exists:**

- **user_id** - Whose favorites list
- **crop_id** - What was saved
- **created_at** - Track when saved, sort by recent

**How It Works:**

1. User taps heart icon on crop → **Saved**
2. Tap again → **Unsaved**
3. All saved crops appear in "Saved Items" screen
4. Badge shows status if crop sold/expired

---

### **TABLE 7: kenya_counties** (47 Kenya Counties Reference)

**Purpose:** Reference table of all 47 Kenya counties for validation

**Why it exists:**
- Data validation (prevent invalid county names)
- Consistent dropdown source (exact same names everywhere)
- Regional grouping (Coast, Central, Rift Valley, etc.)
- Future analytics by region

**Schema:**

| Column | Type | Required | Description |
|--------|------|----------|-------------|
| `id` | SERIAL | ✅ | Primary key (auto-increment) |
| `county_name` | TEXT | ✅ | Official county name (unique) |
| `code` | TEXT | ❌ | County code (e.g., '47' for Nairobi) |
| `region` | TEXT | ❌ | Region (e.g., 'Central', 'Coast') |

**Business Rules:**

✅ Contains all 47 Kenya counties (pre-populated)  
✅ County names are unique (can't duplicate)  
✅ Read-only for users (no INSERT/UPDATE/DELETE)  
✅ Used for dropdown validation in app  

**All 47 Counties:**

1. Baringo, 2. Bomet, 3. Bungoma, 4. Busia, 5. Elgeyo-Marakwet, 6. Embu, 7. Garissa, 8. Homa Bay, 9. Isiolo, 10. Kajiado, 11. Kakamega, 12. Kericho, 13. Kiambu, 14. Kilifi, 15. Kirinyaga, 16. Kisii, 17. Kisumu, 18. Kitui, 19. Kwale, 20. Laikipia, 21. Lamu, 22. Machakos, 23. Makueni, 24. Mandera, 25. Marsabit, 26. Meru, 27. Migori, 28. Mombasa, 29. Murang'a, 30. Nairobi, 31. Nakuru, 32. Nandi, 33. Narok, 34. Nyamira, 35. Nyandarua, 36. Nyeri, 37. Samburu, 38. Siaya, 39. Taita-Taveta, 40. Tana River, 41. Tharaka-Nithi, 42. Trans-Nzoia, 43. Turkana, 44. Uasin Gishu, 45. Vihiga, 46. Wajir, 47. West Pokot

**Regional Grouping:**

- **Nairobi:** Nairobi
- **Central:** Kiambu, Kirinyaga, Murang'a, Nyandarua, Nyeri
- **Coast:** Kilifi, Kwale, Lamu, Mombasa, Taita-Taveta, Tana River
- **Eastern:** Embu, Isiolo, Kitui, Machakos, Makueni, Marsabit, Meru, Tharaka-Nithi
- **North Eastern:** Garissa, Mandera, Wajir
- **Nyanza:** Homa Bay, Kisii, Kisumu, Migori, Nyamira, Siaya
- **Rift Valley:** Baringo, Bomet, Elgeyo-Marakwet, Kajiado, Kericho, Laikipia, Nakuru, Nandi, Narok, Samburu, Trans-Nzoia, Turkana, Uasin Gishu, West Pokot
- **Western:** Bungoma, Busia, Kakamega, Vihiga

**How It Works:**

1. Table pre-populated on database setup
2. App reads counties for dropdown menus
3. User selects county → validated against this table
4. Ensures consistent county names across all data
5. Future: Regional statistics, delivery zones, etc.

---

## 🔗 TABLE RELATIONSHIPS

**Visual Map:**

```
                  profiles
                     |
        ┌────────────┼────────────┐
        |            |            |
    (farmer)     (buyer)      (any user)
        |            |            |
        ↓            ↓            ↓
      crops    conversations  saved_crops
                     |
                     ↓
                 messages
```

**Relationship Details:**

1. **kenya_counties → profiles**: Reference for location_county validation
2. **profiles → crops**: One farmer has many crops (`farmer_id`)
3. **crops → crop_images**: One crop has 1-5 images (`crop_id`)
4. **profiles → conversations**: One user has many conversations (as buyer OR farmer)
5. **profiles → messages**: One user sends many messages (`sender_id`)
6. **crops → saved_crops**: One crop can be saved by many users
7. **profiles → saved_crops**: One user can save many crops
8. **conversations → messages**: One conversation has many messages
   - Each message belongs to one conversation
   - Cascade: Delete conversation → Delete messages
9. **crops → conversations** (One-to-Many, Optional)
   - One crop can be discussed in many conversations
   - Conversation can exist without crop (general chat)
   - Cascade: Delete crop → Set crop_id to NULL

5. **profiles → saved_crops** (One-to-Many)
   - One user can save many crops
   - Cascade: Delete user → Delete their saves

6. **crops → saved_crops** (One-to-Many)
   - One crop can be saved by many users
   - Cascade: Delete crop → Delete all saves

---

## 🔐 SECURITY & ACCESS RULES (RLS)

**Row-Level Security (RLS)** is PostgreSQL's superpower. Rules enforced at **database level**, not app level.

### **profiles Table:**

| Action | Who Can Do It | Rule |
|--------|---------------|------|
| View profile | Everyone | Public profiles visible to all |
| Create profile | Self | Only during signup (auto-created) |
| Edit profile | Self only | `auth.uid() = id` |
| Delete profile | Nobody | Profiles permanent |

### **crops Table:**

| Action | Who Can Do It | Rule |
|--------|---------------|------|
| View available crops | Everyone | Status = 'available' |
| Create crop | Farmers only | `role = 'farmer'` |
| Edit crop | Owner only | `auth.uid() = farmer_id` |
| Delete crop | Owner only | `auth.uid() = farmer_id` |

### **conversations Table:**

| Action | Who Can Do It | Rule |
|--------|---------------|------|
| View conversation | Participants only | `auth.uid() IN (buyer_id, farmer_id)` |
| Create conversation | Participants | Can create if you're buyer or farmer |
| Edit/Delete | Nobody | Immutable once created |

### **messages Table:**

| Action | Who Can Do It | Rule |
|--------|---------------|------|
| View messages | Participants only | Via conversation participant check |
| Send message | Participants only | Must be in conversation |
| Mark as read | Recipient only | Can't mark own messages |
| Delete message | Nobody | Messages permanent |

### **saved_crops Table:**

| Action | Who Can Do It | Rule |
|--------|---------------|------|
| View saved list | Self only | `auth.uid() = user_id` |
| Save crop | Any user | Anyone logged in |
| Unsave crop | Self only | `auth.uid() = user_id` |

---

## 📡 API ENDPOINTS (PostgREST)

Supabase **automatically generates REST API** from your database schema. No backend code needed!

**Base URL:** `https://YOUR_PROJECT.supabase.co/rest/v1/`

### **1. AUTHENTICATION ENDPOINTS**

**Sign Up:**
```
POST /auth/v1/signup
Body: { email, password, options: { data: { name, role } } }
```

**Login:**
```
POST /auth/v1/token?grant_type=password
Body: { email, password }
```

**Logout:**
```
POST /auth/v1/logout
```

**Get Current User:**
```
GET /auth/v1/user
Headers: { Authorization: Bearer JWT_TOKEN }
```

### **2. CROPS ENDPOINTS**

**Get All Available Crops:**
```
GET /crops?status=eq.available&select=*,profiles(name,avatar_url)
```

**Get Crops in County:**
```
GET /crops?location_county=eq.Kiambu&status=eq.available
```

**Get Single Crop:**
```
GET /crops?id=eq.CROP_UUID&select=*,profiles(*)
```

**Create Crop (Farmer Only):**
```
POST /crops
Body: { crop_name, category, price, unit, quantity_available, location_county, ... }
```

**Update Crop (Owner Only):**
```
PATCH /crops?id=eq.CROP_UUID
Body: { price: 45.00, quantity_available: 300 }
```

**Delete Crop:**
```
DELETE /crops?id=eq.CROP_UUID
```

**Search Crops:**
```
GET /crops?crop_name=ilike.*tomato*&status=eq.available
```

**Filter by Category:**
```
GET /crops?category=eq.Vegetables&status=eq.available
```

### **3. MESSAGING ENDPOINTS**

**Get My Conversations:**
```
GET /conversations?or=(buyer_id.eq.MY_UUID,farmer_id.eq.MY_UUID)&select=*,buyer:profiles!buyer_id(*),farmer:profiles!farmer_id(*),crop:crops(crop_name)
```

**Get Messages in Conversation:**
```
GET /messages?conversation_id=eq.CONV_UUID&order=created_at.asc
```

**Send Message:**
```
POST /messages
Body: { conversation_id, sender_id, message_text }
```

**Mark Messages as Read:**
```
PATCH /messages?conversation_id=eq.CONV_UUID&is_read=eq.false&sender_id=neq.MY_UUID
Body: { is_read: true }
```

**Get Unread Count:**
```
GET /messages?is_read=eq.false&sender_id=neq.MY_UUID&select=count
```

### **4. SAVED CROPS ENDPOINTS**

**Get My Saved Crops:**
```
GET /saved_crops?user_id=eq.MY_UUID&select=*,crop:crops(*,farmer:profiles(*))
```

**Save Crop:**
```
POST /saved_crops
Body: { user_id, crop_id }
```

**Unsave Crop:**
```
DELETE /saved_crops?user_id=eq.MY_UUID&crop_id=eq.CROP_UUID
```

**Check if Saved:**
```
GET /saved_crops?user_id=eq.MY_UUID&crop_id=eq.CROP_UUID&select=count
```

### **5. STORAGE ENDPOINTS**

**Upload Crop Image:**
```
POST /storage/v1/object/crop-images/FARMER_UUID/TIMESTAMP.jpg
Headers: { Authorization: Bearer JWT_TOKEN, Content-Type: image/jpeg }
Body: (binary image data)
```

**Upload Profile Avatar:**
```
POST /storage/v1/object/profile-images/USER_UUID/avatar.jpg
```

**Get Public URL:**
```
GET /storage/v1/object/public/crop-images/FARMER_UUID/TIMESTAMP.jpg
```

**Delete Image:**
```
DELETE /storage/v1/object/crop-images/FARMER_UUID/TIMESTAMP.jpg
```

### **6. CUSTOM RPC ENDPOINTS**

**Nearby Crops (by County):**
```
POST /rpc/crops_in_county
Body: { county_name: "Kiambu" }
Returns: Crops in that county, sorted by newest
```

**Increment Crop View:**
```
POST /rpc/increment_crop_view
Body: { crop_uuid: "..." }
```

---

## 🎯 DATA VALIDATION RULES

**Validation happens in 2 places:**
1. **Flutter App** - Immediate user feedback
2. **Supabase Database** - Final security enforcement

### **profiles Validation:**

| Field | Rules |
|-------|-------|
| email | Valid format (@domain.com), unique, max 100 chars |
| name | 2-50 chars, letters/spaces/hyphens only |
| phone | Optional; if provided: +254XXXXXXXXX format |
| role | Must be 'farmer' or 'buyer' |
| bio | Max 500 chars |
| location_county | Must be from predefined list of 47 counties |

### **crops Validation:**

| Field | Rules |
|-------|-------|
| crop_name | 3-100 chars, no special chars except space/hyphen |
| category | Must be one of 8 predefined categories |
| price | > 0, max 2 decimals, max 1,000,000 |
| unit | Must be from predefined units list |
| quantity_available | >= 0 (can be zero for "out of stock") |
| description | Max 1000 chars |

### **messages Validation:**

| Field | Rules |
|-------|-------|
| message_text | 1-1000 chars, cannot be empty after trim |

---

## 🌟 ENHANCED FEATURES FOR BEST AI-BUILT APP

### **1. Location System (Simplified & Smart)**

**47 Counties Dropdown:**
```
Nairobi, Mombasa, Kisumu, Nakuru, Kiambu, Uasin Gishu,
Kakamega, Bungoma, Machakos, Kilifi, Nyeri, Meru, 
Nandi, Kericho, Bomet, Narok, Kajiado, Laikipia, ...
```

**Sub-counties (Optional Precision):**
- Kiambu County → Kiambu Town, Thika, Limuru, Kikuyu, Ruiru
- Nakuru County → Nakuru Town, Naivasha, Gilgil, Molo

**Filtering:**
- "Crops in **my county**" - Default view
- "Crops in **nearby counties**" - Expand search
- "Crops **nationwide**" - See everything

**Benefits:**
✅ No GPS permissions needed  
✅ Works offline  
✅ Battery-friendly  
✅ Privacy-friendly (no exact location tracking)  
✅ Simple UX (dropdown, not map)  

### **2. Real-time Everything**

✅ **New messages** appear instantly (WebSocket)  
✅ **Crop status changes** update live (sold → shows immediately)  
✅ **New listings** appear without refresh  
✅ **Read receipts** update in real-time  

### **3. Optimistic UI**

✅ **Instant feedback** - Actions appear successful immediately  
✅ **Background sync** - Actual save happens in background  
✅ **Rollback on error** - If save fails, revert UI  

### **4. Offline-First**

✅ **Cache recent data** - Browse crops without internet  
✅ **Queue actions** - Save, like, message while offline  
✅ **Sync when online** - Auto-upload queued actions  

### **5. Smart Caching**

✅ **Image caching** - Load images once, show instantly later  
✅ **Data caching** - Don't re-fetch unchanged data  
✅ **Stale-while-revalidate** - Show cached, update in background  

---

## ✅ PHASE 1 DELIVERABLES

**What We Have NOW (Already Created):**

✅ `supabase/migrations/0001_schema.sql` - All tables, enums, triggers  
✅ `supabase/migrations/0002_policies.sql` - RLS security policies  
✅ `supabase/migrations/0003_storage.sql` - Image storage buckets  
✅ `supabase/migrations/0004_functions.sql` - Custom SQL functions  

**Database Schema:**
- 5 tables designed ✅
- Relationships defined ✅
- RLS policies configured ✅
- Storage buckets ready ✅

**API Surface:**
- 30+ REST endpoints auto-generated ✅
- Real-time subscriptions enabled ✅
- Authentication endpoints ready ✅
- Storage endpoints ready ✅

**Business Logic:**
- Validation rules documented ✅
- Security rules enforced ✅
- Data relationships clear ✅

---

## 🚀 NEXT STEPS

**Phase 1 is COMPLETE.** Your database is production-ready!

**Ready for Phase 2?**
→ UI/UX Architecture & Flutter Foundation

---

**Status:** ✅ ENHANCED & APPROVED  
**Next Phase:** Phase 2 - UI/UX Architecture  
**Database:** READY  
**API:** READY  
**Security:** READY  
**Let's Build!** 🚀
