# 📘 PHASE 2: FLUTTER ARCHITECTURE & PROJECT SETUP (ENHANCED)

**🎯 Status:** Enhanced for Cross-Platform Excellence  
**📅 Updated:** November 19, 2025  
**🚀 Platform:** Flutter 3.16+ (iOS + Android + Web)  
**🏗️ Architecture:** Clean Architecture (4 Layers)  

---

## ✅ WHAT'S DIFFERENT FROM ORIGINAL

### **Key Changes:**
| Original (Android) | Enhanced (Flutter) |
|-------------------|-------------------|
| Platform: Android only | **iOS + Android + Web** |
| Language: Kotlin + XML | **Dart + Flutter Widgets** |
| Architecture: MVVM | **Clean Architecture (4 layers)** |
| State: LiveData/ViewModel | **Riverpod** |
| Navigation: Intents | **GoRouter (type-safe)** |
| UI: Material Components | **Material 3** |
| Location: GPS/Google Maps | **County dropdowns (simplified)** |

---

## 🎯 PHASE 2 OVERVIEW

**What We're Building:**
1. ✅ Flutter project structure (Clean Architecture)
2. ✅ Material 3 theme system (agriculture colors)
3. ✅ Navigation with GoRouter (11 screens)
4. ✅ Riverpod state management setup
5. ✅ Reusable widget library
6. ✅ Kenya counties dropdown data

**Why Flutter?**
- ✅ **Single codebase** → 3 platforms
- ✅ **Hot reload** → 5x faster dev
- ✅ **Material 3** → Modern UI
- ✅ **Better performance** → Near-native speed
- ✅ **Larger community** → More packages

---

## 📁 PROJECT STRUCTURE (Clean Architecture)

```
agriconnect/
├── lib/
│   ├── main.dart                    # App entry point
│   │
│   ├── domain/                      # 🏛️ BUSINESS LOGIC (Pure Dart)
│   │   ├── entities/                # User, Crop, Message, etc.
│   │   ├── repositories/            # Abstract interfaces
│   │   └── enums/                   # UserRole, CropCategory, etc.
│   │
│   ├── application/                 # 🔄 STATE MANAGEMENT
│   │   ├── notifiers/               # Riverpod state notifiers
│   │   └── providers/               # Riverpod providers
│   │
│   ├── infrastructure/              # 🔧 EXTERNAL SERVICES
│   │   ├── repositories/            # Concrete implementations
│   │   ├── services/                # Supabase, storage
│   │   └── models/                  # DTOs (JSON ↔ Entities)
│   │
│   ├── presentation/                # 🎨 USER INTERFACE
│   │   ├── screens/                 # 11 main screens
│   │   │   ├── auth/                # Login, Register
│   │   │   ├── home/                # Browse, Detail
│   │   │   ├── listing/             # Add, Edit, MyListings
│   │   │   ├── messaging/           # Conversations, Chat
│   │   │   ├── profile/             # Profile, Settings
│   │   │   └── main/                # Bottom nav container
│   │   ├── widgets/                 # Reusable components
│   │   └── router/                  # GoRouter config
│   │
│   └── core/                        # 🛠️ UTILITIES
│       ├── theme/                   # Material 3 theme
│       ├── constants/               # Counties, categories
│       └── utils/                   # Validators, helpers
│
├── assets/                          # Images, fonts
└── pubspec.yaml                     # Dependencies
```

**Layer Explanation:**

1. **Domain Layer** - Pure business logic (no Flutter)
2. **Application Layer** - State management (Riverpod)
3. **Infrastructure Layer** - External services (Supabase)
4. **Presentation Layer** - UI (Screens + Widgets)

**Dependency Rule:** Outer layers depend on inner layers, never the reverse.

---

## 📦 KEY DEPENDENCIES

```yaml
dependencies:
  # State Management
  flutter_riverpod: ^2.4.9          # Reactive state
  
  # Backend (Supabase Only!)
  supabase_flutter: ^2.0.3          # Auth + DB + Storage + Realtime
  
  # Navigation
  go_router: ^12.1.3                # Type-safe routing
  
  # Local Storage
  shared_preferences: ^2.2.2        # Simple key-value
  hive_flutter: ^1.1.0              # Fast local DB
  
  # UI Components
  cached_network_image: ^3.3.0     # Image caching
  shimmer: ^3.0.0                   # Loading placeholders
  
  # Image Handling
  image_picker: ^1.0.5              # Camera/gallery
  flutter_image_compress: ^2.1.0   # Compression
  
  # Utilities
  intl: ^0.19.0                     # Date/currency formatting
  timeago: ^3.6.0                   # "2h ago"
  uuid: ^4.2.2                      # Generate IDs
  logger: ^2.0.2                    # Logging
```

**Total:** ~25 packages (all production-ready)

---

## 🎨 MATERIAL 3 THEME

### **Color Palette (Agriculture Theme):**

```dart
// Primary: Green (Growth, Nature)
Primary:       #2E7D32  (Deep green)
PrimaryLight:  #4CAF50  (Bright green)
PrimaryDark:   #1B5E20  (Forest green)

// Secondary: Brown (Earth, Soil)
Secondary:     #795548  (Brown)
SecondaryLight:#8D6E63  
SecondaryDark: #5D4037  

// Accent: Orange (Harvest, Energy)
Accent:        #FF9800  (Orange)
AccentLight:   #FFB74D
AccentDark:    #F57C00

// Status Colors
Success:       #4CAF50  (Green)
Warning:       #FF9800  (Orange)
Error:         #F44336  (Red)
Info:          #2196F3  (Blue)
```

### **Typography:**
- **Font Family:** Poppins (Google Fonts)
- **Sizes:** 12sp (caption) → 24sp (headline)

### **Component Styles:**
- **Cards:** 12dp corner radius, 2dp elevation
- **Buttons:** 8dp corner radius, prominent primary action
- **Input Fields:** Outlined style, 8dp corners

---

## 🧭 NAVIGATION SYSTEM (GoRouter)

### **Route Structure:**

```
/splash                           # Initial screen
/auth/login                       # Login screen
/auth/register                    # Register screen

/                                 # Main screen (bottom nav)
├── /crop/:id                    # Crop detail
├── /listing/add                 # Add listing
├── /listing/:id/edit            # Edit listing
├── /my-listings                 # Farmer's inventory
├── /saved-crops                 # Saved items
├── /chat/:id                    # Chat screen
└── /profile                     # User profile
    ├── /profile/edit            # Edit profile
    └── /profile/settings        # Settings
```

### **Auth Guard:**
```dart
redirect: (context, state) {
  final isLoggedIn = authState.value?.user != null;
  final isAuthRoute = state.location.contains('/auth');
  
  if (!isLoggedIn && !isAuthRoute) return '/auth/login';
  if (isLoggedIn && isAuthRoute) return '/';
  return null;
}
```

---

## 🖼️ 12 MAIN SCREENS (ACTUAL IMPLEMENTATION)

### **Navigation Approach:**
**Enhanced:** Direct navigation with GoRouter (no bottom nav)
- Simpler architecture
- Better deep linking
- More flexible routing

### **1. LoginScreen** (`/login`)

- **Purpose:** User authentication
- **Form Fields:**
  - Email input
  - Password input (with show/hide toggle)
- **Actions:**
  - Login button
  - "Don't have account? Register" link
- **Flow:** Validate → Supabase Auth → Navigate to Home
- **File:** `lib/presentation/screens/auth/login_screen.dart`

### **2. RegisterScreen** (`/register`)
- **Purpose:** New user signup
- **Form Fields:**
  - Name input (2-50 chars)
  - Email input (validated)
  - Phone input (optional, Kenya format)
  - Password input (min 6 chars)
  - **Role selector:** Farmer / Buyer (radio buttons)
  - **County dropdown:** 47 Kenya counties
  - **Sub-county:** Optional text input
- **Flow:** Validate → Create auth → Create profile → Navigate to Home
- **File:** `lib/presentation/screens/auth/register_screen.dart`

### **3. HomeScreen** (`/`) - Dashboard Hub
- **Purpose:** Browse available crops
- **Layout:**
  - Search bar (top)
  - Filter button → Opens filter sheet
  - Crop grid (2 columns, staggered)
- **Features:**
  - Real-time search (debounced)
  - County filter (dropdown)
  - Category chips
  - Pull-to-refresh
  - Save/unsave hearts
- **Empty State:** "No crops yet"
- **Loading:** Shimmer placeholders

- **Purpose:** View full crop information
- **Sections:**
  - **Image carousel:** Swipeable images with indicators
  - **Price card:** "KSh 50/kg • 500kg available"
  - **Details cards:**
    - Available quantity
    - Category badge
    - Location (county + sub-county)
    - Posted date
  - **Description:** Full text expandable
  - **Seller card:** Avatar, name, county, "Contact Seller" button
- **Actions:**
  - Save/unsave toggle (heart icon, dynamic state)
  - **Contact Seller** → Creates conversation
  - Hidden if viewing own crop
- **File:** `lib/presentation/screens/crops/crop_detail_screen.dart`

### **6. AddCropScreen** (`/add-crop`) - Create Listing
- **Purpose:** Create new crop listing
- **Form:**
  - **Image picker:** Camera + Gallery buttons
  - Crop name input
  - **Category dropdown:** 8 categories
  - Price input (numeric, currency)
  - **Unit dropdown:** kg, bag, crate, etc.
  - Quantity input
  - Description textarea (optional, 1000 chars max)
  - **County dropdown:** 47 counties
  - **Sub-county input:** Optional text field
- **Validation:** Real-time field validation
- **Flow:** Compress image → Upload to storage → Create crop record

### **8. EditListingScreen** (`/listing/:id/edit`)
- **Same as AddListingScreen** but:
  - Pre-filled with existing data
  - Button says "Update Listing"
  - Additional: "Mark as Sold" button
  - Can delete listing

- **Purpose:** Farmer's crop management dashboard
- **Layout:**
  - List view of farmer's crops
  - Each card shows:
    - Crop image
    - Name, price, quantity
    - Status badge (Available/Sold/Expired)
    - Posted date
- **Actions per crop:**
  - **Mark as Sold** (if available) → Confirmation dialog
  - **Edit** (placeholder for future)
  - **Delete** → Confirmation dialog, removes crop + images
- **Features:**
  - Pull-to-refresh
  - Click card to view details
  - Status color coding (green/blue/red)
- **Empty State:** "No Listings Yet" with "Add Listing" button
- **File:** `lib/presentation/screens/crops/my_listings_screen.dart`

### **8. SavedCropsScreen** (`/saved`) - Bookmarked Crops
- **Purpose:** Buyer's bookmarked crops
- **Layout:** Same grid as HomeScreen
- **Features:**
  - Status badges (available, sold)
  - Remove button (X icon)
- **Empty State:** "No saved crops. Tap ♥ on crops you like."

- **Purpose:** All user conversations
- **Layout:**
  - Conversation list (vertical)
  - Each item shows:
    - Avatar (or initials fallback)
    - Other user's name
    - Crop emoji 🌾 (if about specific crop)
    - Last message preview (truncated)
    - Time ago (e.g., "2 hours ago")
    - Unread count badge (if > 0)
- **Features:**
  - Bold text for unread conversations
  - Pull-to-refresh
  - Click to open chat
  - Total unread badge in app bar
- **Sort:** Most recent first
- **Empty State:** "No Conversations" with "Browse Crops" button
- **File:** `lib/presentation/screens/messages/conversations_screen.dart`

### **10. ChatScreen** (`/chat/:id`) - Real-Time Messaging
- **Purpose:** One-on-one chat between buyer and farmer
- **Layout:**
  - Message bubbles:
    - **My messages:** Right-aligned, primary color
    - **Other messages:** Left-aligned, grey, with avatar
  - Date dividers ("Today", "Yesterday", "MMM dd, yyyy")
  - Timestamps on each message (HH:mm format)
- **Features:**
  - Read receipts:
    - ✓ Single check (sent)
    - ✓✓ Double check blue (read)
  - Auto-scroll to bottom on new messages
  - Auto-mark as read when opening
  - Message input with send button
  - Multi-line input support
- **Empty State:** "No messages yet" with prompt
- **File:** `lib/presentation/screens/messages/chat_screen.dart`

### **11. ProfileScreen** (`/profile`) - User Profile View
- **Purpose:** View user profile information
- **Layout:**
  - Profile avatar (large, with role badge)
  - User name
  - Role badge (Farmer/Buyer with icon)
  - Profile detail cards:
    - Email
    - Phone (if set)
    - Location (county + sub-county)
    - Bio (if set)
    - Member since date
- **Actions:**
  - Edit icon in app bar → Navigate to edit
  - Quick action buttons:
    - My Listings (farmers)
    - Saved Crops
    - Messages
  - Logout button (with confirmation)
- **File:** `lib/presentation/screens/profile/profile_screen.dart`

### **12. EditProfileScreen** (`/edit-profile`) - Update Profile
- **Purpose:** Edit user profile information
- **Form:**
  - Avatar picker (tap to change photo)
  - Name input
  - Phone input (optional)
  - **County dropdown:** 47 counties
  - Sub-county input (optional)
  - Bio textarea (optional, 200 chars)
- **Flow:**
  1. Pre-fill with current data
  2. Allow edits
  3. Upload new avatar if changed
  4. Update profile in database
  5. Navigate back with success
- **File:** `lib/presentation/screens/profile/edit_profile_screen.dart`

---

## 🎨 REUSABLE WIDGETS

### **Common Widgets:**

**1. AppButton**
```dart
AppButton(
  text: 'Login',
  onPressed: () {},
  isLoading: false,
  variant: ButtonVariant.primary, // primary, secondary, outline
)
```

**2. AppTextField**
```dart
AppTextField(
  label: 'Email',
  controller: emailController,
  validator: Validators.email,
  keyboardType: TextInputType.emailAddress,
)
```

**3. CountyDropdown**
```dart
CountyDropdown(
  value: selectedCounty,
  onChanged: (county) => setState(() => selectedCounty = county),
  counties: kenyaCounties, // 47 counties
)
```

**4. CropCard**
```dart
CropCard(
  crop: cropEntity,
  onTap: () => context.push('/crop/${crop.id}'),
  onSave: () => ref.read(cropNotifier).toggleSave(crop.id),
)
```

**5. LoadingShimmer**
```dart
LoadingShimmer.cropGrid() // Crop grid skeleton
LoadingShimmer.list()      // List skeleton
LoadingShimmer.detail()    // Detail page skeleton
```

**6. EmptyState**
```dart
EmptyState(
  icon: Icons.search_off,
  title: 'No crops found',
  subtitle: 'Try adjusting your filters',
  action: EmptyStateAction(
    text: 'Clear Filters',
    onTap: () => clearFilters(),
  ),
)
```

**7. ErrorView**
```dart
ErrorView(
  error: error,
  onRetry: () => refetch(),
)
```

---

## 🔄 DATA FLOW EXAMPLE

**User Opens App:**

```
1. main.dart → ProviderScope wraps app
   ↓
2. app.dart → MaterialApp.router(routerConfig: goRouter)
   ↓
3. GoRouter checks auth state → Splash or Login
   ↓
4. User logs in → Supabase Auth creates session
   ↓
5. authStateProvider notifies all listeners
   ↓
6. GoRouter redirects to MainScreen
   ↓
7. HomeScreen loads → ref.watch(cropsProvider)
   ↓
8. cropsProvider → cropNotifier.fetchCrops()
   ↓
9. cropNotifier → cropRepository.getAllCrops()
   ↓
10. cropRepository → supabaseService.from('crops').select()
   ↓
11. Supabase returns JSON → DTO converts to entities
   ↓
12. cropNotifier updates state
   ↓
13. HomeScreen rebuilds with crop data
   ↓
14. CropCards render in grid
```

---

## 🌟 SIMPLIFIED LOCATION SYSTEM

### **No GPS, No Maps, No Complexity!**

**Instead of:**
- ❌ Google Maps API (costs money, complex)
- ❌ GPS coordinates (privacy concerns, battery drain)
- ❌ Haversine distance calculation (overkill)
- ❌ "5.2km away" (requires real-time location)

**We Use:**
- ✅ **County dropdown** (47 predefined options)
- ✅ **Sub-county text field** (optional precision)
- ✅ **Filter:** "Show crops in my county"
- ✅ **Simple, fast, works offline**

### **Kenya Counties List:**

```dart
// core/constants/kenya_counties.dart

const List<String> kenyaCounties = [
  'Baringo', 'Bomet', 'Bungoma', 'Busia', 'Elgeyo-Marakwet',
  'Embu', 'Garissa', 'Homa Bay', 'Isiolo', 'Kajiado',
  'Kakamega', 'Kericho', 'Kiambu', 'Kilifi', 'Kirinyaga',
  'Kisii', 'Kisumu', 'Kitui', 'Kwale', 'Laikipia',
  'Lamu', 'Machakos', 'Makueni', 'Mandera', 'Marsabit',
  'Meru', 'Migori', 'Mombasa', 'Murang\'a', 'Nairobi',
  'Nakuru', 'Nandi', 'Narok', 'Nyamira', 'Nyandarua',
  'Nyeri', 'Samburu', 'Siaya', 'Taita-Taveta', 'Tana River',
  'Tharaka-Nithi', 'Trans-Nzoia', 'Turkana', 'Uasin Gishu',
  'Vihiga', 'Wajir', 'West Pokot',
];

// Optional: Popular sub-counties for autocomplete
const Map<String, List<String>> popularSubCounties = {
  'Nairobi': ['Westlands', 'Dagoretti', 'Langata', 'Embakasi'],
  'Kiambu': ['Kiambu Town', 'Thika', 'Limuru', 'Kikuyu'],
  'Nakuru': ['Nakuru Town', 'Naivasha', 'Gilgil', 'Molo'],
  // ... more as needed
};
```

### **Filter UI:**

```dart
// Filter bottom sheet
DropdownButton<String>(
  value: selectedCounty,
  hint: Text('Select County'),
  items: kenyaCounties.map((county) {
    return DropdownMenuItem(
      value: county,
      child: Text(county),
    );
  }).toList(),
  onChanged: (county) {
    setState(() => selectedCounty = county);
    filterCrops(county: county);
  },
)
```

**Benefits:**
- ✅ No API keys needed
- ✅ No permissions required
- ✅ Works 100% offline
- ✅ Privacy-friendly
- ✅ Battery-friendly
- ✅ Simple UX
- ✅ Fast queries: `WHERE location_county = 'Kiambu'`

---

## 🏆 ENHANCED FEATURES

### **1. Real-time Everything**
- ✅ New messages appear instantly (WebSocket)
- ✅ Crop status changes update live
- ✅ Conversation list updates automatically

### **2. Optimistic UI**
- ✅ Actions appear successful immediately
- ✅ Background sync happens async
- ✅ Rollback if error occurs

### **3. Offline Support**
- ✅ Cache recent crops locally
- ✅ Queue actions (save, message) while offline
- ✅ Auto-sync when back online

### **4. Smart Caching**
- ✅ Image caching (CachedNetworkImage)
- ✅ Data caching (Hive)
- ✅ Stale-while-revalidate pattern

### **5. Beautiful Loading States**
- ✅ Shimmer placeholders (not spinners)
- ✅ Skeleton screens
- ✅ Progress indicators for uploads

### **6. Error Handling**
- ✅ Friendly error messages
- ✅ Retry buttons
- ✅ Different error types (network, server, not found)

### **7. Animations**
- ✅ Smooth transitions (300ms)
- ✅ Hero animations (image → detail)
- ✅ Micro-interactions (button press, heart save)

---

## 📊 PROJECT STATISTICS

| Category | Count | Lines of Code |
|----------|-------|---------------|
| **Domain** | 10 files | ~800 |
| **Application** | 8 files | ~600 |
| **Infrastructure** | 10 files | ~1,200 |
| **Presentation** | 35 files | ~3,000 |
| **Core** | 12 files | ~1,000 |
| **Config** | 3 files | ~200 |
| **TOTAL** | **78 files** | **~6,800 lines** |

**Estimated Time:** 12-16 hours for Phase 2

---

## ✅ PHASE 2 DELIVERABLES

**Architecture:**
- ✅ Clean Architecture (4 layers defined)
- ✅ Dependency rule established
- ✅ File structure planned

**State Management:**
- ✅ Riverpod configured
- ✅ Provider patterns defined
- ✅ State notifiers planned

**Navigation:**
- ✅ GoRouter configured
- ✅ 11 routes defined
- ✅ Auth guards implemented

**UI Foundation:**
- ✅ Material 3 theme
- ✅ Agriculture color palette
- ✅ Typography defined
- ✅ Component styles set

**Screens:**
- ✅ 11 main screens specified
- ✅ Screen layouts defined
- ✅ User flows documented

**Widgets:**
- ✅ Reusable widget library planned
- ✅ Common components defined

**Constants:**
- ✅ 47 Kenya counties list
- ✅ Crop categories (8)
- ✅ Crop units (8)

---

## 🚀 SUCCESS CRITERIA

At the end of Phase 2:

✅ Project structure created  
✅ Dependencies installed (`flutter pub get` runs)  
✅ Theme renders correctly  
✅ Navigation works (can navigate between screens)  
✅ All screen files created (even if empty)  
✅ County dropdown works  
✅ Hot reload functional  
✅ No build errors  

---

## 📝 NEXT STEPS

**Phase 2 Complete!** Architecture is ready.

**Ready for Phase 3:**
→ Implement Authentication System
→ Connect to Supabase Auth
→ Build Login/Register screens
→ Session persistence

---

**Status:** ✅ ENHANCED & APPROVED  
**Platform:** Flutter (iOS + Android + Web)  
**Architecture:** Clean Architecture  
**Complexity:** Simplified (no GPS/Maps)  
**Quality:** Production-ready  

**Let's build!** 🚀
