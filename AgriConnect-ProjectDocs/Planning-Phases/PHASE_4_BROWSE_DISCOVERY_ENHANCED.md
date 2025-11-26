# 🔍 PHASE 4: BROWSE & DISCOVERY (ENHANCED)

**🎯 Status:** Enhanced for Flutter + Simplified Location  
**📅 Updated:** November 19, 2025  
**🌾 Core Feature:** Crop Marketplace  
**📍 Location:** County-based filtering (No GPS!)  

---

## ✅ WHAT'S DIFFERENT FROM ORIGINAL

| Original (Android) | Enhanced (Flutter) |
|-------------------|-------------------|
| GPS distance calculation | **County dropdown filtering** |
| Google Maps integration | **No maps needed** |
| "5.2km away" | **"Kiambu County"** |
| Complex Haversine formula | **Simple WHERE query** |
| RecyclerView | **GridView with staggered layout** |
| XML layouts | **Flutter widgets** |

---

## 🎯 PHASE 4 OVERVIEW

**What We're Building:**

1. ✅ **HomeScreen** - Browse available crops in grid
2. ✅ **CropDetailScreen** - View full crop information
3. ✅ **SavedCropsScreen** - Bookmarked crops
4. ✅ **Search** - Real-time crop search
5. ✅ **Filter** - County + category filtering
6. ✅ **Save/Unsave** - Bookmark functionality
7. ✅ **Contact Seller** - Initiate conversations

**Core Features:**
- Grid layout (2 columns, staggered)
- Real-time search with debouncing
- County-based filtering (dropdown)
- Category chips (8 categories)
- Pull-to-refresh
- Infinite scroll pagination
- Save/unsave toggle (heart icon)
- Contact seller button

---

## 📱 SCREEN 1: HOME SCREEN (Browse Crops)

### **UI Layout:**

```
┌──────────────────────────────┐
│  AgriConnect        [🔔]     │ ← AppBar + notifications
├──────────────────────────────┤
│  ┌────────────────────────┐  │
│  │ 🔍 Search crops...     │  │ ← Search bar
│  └────────────────────────┘  │
│                              │
│  [Filter] [All] [Veggies]... │ ← Category chips
│                              │
│  ┌────────┐  ┌────────┐     │
│  │ Crop 1 │  │ Crop 2 │     │
│  │ Image  │  │ Image  │     │
│  │ Name   │  │ Name   │     │
│  │ Price  │  │ Price  │     │
│  │ County │  │ County │     │
│  │   [♥]  │  │   [♥]  │     │ ← Save button
│  └────────┘  └────────┘     │
│                              │
│  ┌────────┐  ┌────────┐     │
│  │ Crop 3 │  │ Crop 4 │     │
│  │  ...   │  │  ...   │     │
│  └────────┘  └────────┘     │
│                              │
│  [Load more...]              │ ← Pagination
│                              │
└──────────────────────────────┘
```

### **Components:**

**1. Search Bar**
- Real-time search (debounced 300ms)
- Searches: crop name, description
- Case-insensitive
- Clear button (X) when text entered

**2. Filter Button**
- Opens bottom sheet with filters:
  - County dropdown (47 options + "All")
  - Min/Max price range sliders
  - Sort by: Newest, Price (low-high), Price (high-low)
- Shows active filter count badge

**3. Category Chips**
- Horizontal scrollable row
- 9 chips: "All" + 8 categories
- Selected chip: Primary color background
- Tap to filter by category

**4. Crop Grid**
- 2 columns
- Staggered layout (different heights based on image aspect ratio)
- Pull-to-refresh (reload data)
- Infinite scroll (load more on bottom reached)
- Shimmer loading while fetching

**5. Crop Card** (Grid Item)
```
┌─────────────────┐
│                 │
│  [Crop Image]   │ ← CachedNetworkImage
│                 │
│  [♥]            │ ← Save toggle (top-right overlay)
├─────────────────┤
│ Organic Tomatoes│ ← Crop name (max 2 lines)
│ KSH 50/kg       │ ← Price + unit
│ 📍 Kiambu       │ ← County (icon + text)
│ [Available]     │ ← Status badge (green)
└─────────────────┘
```

### **Data Flow:**

```dart
// Fetch crops
final cropsProvider = FutureProvider.autoDispose.family<List<Crop>, CropFilters>(
  (ref, filters) async {
    return await ref.read(cropRepositoryProvider).getCrops(filters);
  },
);

// Apply filters
class CropFilters {
  final String? searchQuery;
  final String? county;
  final CropCategory? category;
  final double? minPrice;
  final double? maxPrice;
  final CropSortBy sortBy;
}
```

### **Business Rules:**

✅ Only show crops with `status = 'available'`  
✅ Hide expired crops (expires_at < now)  
✅ Default sort: Newest first  
✅ County filter: Match exact county name  
✅ Search: Match crop_name OR description (case-insensitive)  
✅ Pagination: 20 crops per page  
✅ Cache results for 5 minutes  

### **Simplified Location Filter:**

**No GPS, Just Dropdown!**

```dart
// Filter bottom sheet
DropdownButton<String>(
  value: selectedCounty,
  hint: Text('All Counties'),
  items: [
    DropdownMenuItem(value: null, child: Text('All Counties')),
    ...kenyaCounties.map((county) {
      return DropdownMenuItem(
        value: county,
        child: Text(county),
      );
    }),
  ],
  onChanged: (county) {
    setState(() => selectedCounty = county);
    applyFilters();
  },
)
```

**Supabase Query:**

```dart
// Fetch crops by county
Future<List<Crop>> getCrops({String? county}) async {
  var query = supabase
    .from('crops')
    .select('*, profiles!farmer_id(*)')
    .eq('status', 'available')
    .order('created_at', ascending: false);
  
  if (county != null) {
    query = query.eq('location_county', county);
  }
  
  final data = await query;
  return data.map((json) => Crop.fromJson(json)).toList();
}
```

**Benefits:**
✅ Fast queries (indexed column)  
✅ No GPS permissions needed  
✅ Works offline (cached data)  
✅ Simple UX (dropdown, not map)  
✅ Privacy-friendly  

---

## 📱 SCREEN 2: CROP DETAIL SCREEN

### **UI Layout:**

```
┌──────────────────────────────┐
│  [<]                  [♥][⋮] │ ← Back, Save, Menu
├──────────────────────────────┤
│                              │
│  [─────────────]             │
│  │Crop Image  │ ← ← ← ← ←   │ ← Swipeable gallery
│  [─────────────]             │
│   • • •  (3 images)          │ ← Page indicators
│                              │
├──────────────────────────────┤
│  Organic Tomatoes            │ ← Crop name
│  🟢 Available                │ ← Status
│                              │
│  ┌────────────────────────┐ │
│  │ KSH 50 per kg          │ │ ← Price card
│  │ 500 kg available       │ │
│  └────────────────────────┘ │
│                              │
│  📖 Description              │
│  Fresh organic tomatoes      │
│  grown without pesticides... │
│  [Read more]                 │
│                              │
│  📍 Location                 │
│  Kiambu County               │ ← County only
│  Kikuyu Sub-county           │ ← Optional
│                              │
│  👤 Seller                   │
│  ┌────────────────────────┐ │
│  │ [Avatar] John Farmer   │ │
│  │ ⭐ 4.8 • 24 crops      │ │
│  │ Member since Jan 2024  │ │
│  └────────────────────────┘ │
│                              │
│  📊 Details                  │
│  Category: Vegetables        │
│  Posted: 2 days ago          │
│  Views: 124                  │
│                              │
│  [ Contact Seller ]          │ ← Primary action
│                              │
└──────────────────────────────┘
```

### **Components:**

**1. Image Gallery**
- Swipeable PageView
- Pinch-to-zoom (PhotoView widget)
- Page indicators (dots)
- Hero animation from grid

**2. Price Card**
- Highlighted container
- Large price text
- Quantity available
- Unit label

**3. Description**
- Expandable text ("Read more" if > 3 lines)
- Formatted text (line breaks preserved)

**4. Location Card**
- County name (bold)
- Sub-county (optional, lighter text)
- No map, no coordinates

**5. Seller Card**
- Avatar (CachedNetworkImage)
- Name (tap to view profile)
- Rating + total crops
- Member since date

**6. Contact Button**
- Fixed at bottom (sticky)
- Primary color
- Disabled if current user is the farmer (owner)
- Shows "Edit" and "Delete" buttons if owner

### **Actions:**

**Save/Unsave:**
```dart
Future<void> toggleSave(String cropId) async {
  final isSaved = await checkIfSaved(cropId);
  
  if (isSaved) {
    await supabase.from('saved_crops')
      .delete()
      .match({'user_id': currentUserId, 'crop_id': cropId});
  } else {
    await supabase.from('saved_crops')
      .insert({'user_id': currentUserId, 'crop_id': cropId});
  }
  
  // Update UI optimistically
  ref.invalidate(savedCropsProvider);
}
```

**Contact Seller:**
```dart
Future<void> contactSeller() async {
  // Check if conversation exists
  final existing = await supabase
    .from('conversations')
    .select('id')
    .match({
      'buyer_id': currentUserId,
      'farmer_id': crop.farmerId,
      'crop_id': crop.id,
    })
    .maybeSingle();
  
  if (existing != null) {
    // Open existing conversation
    context.push('/chat/${existing['id']}');
  } else {
    // Create new conversation
    final newConv = await supabase
      .from('conversations')
      .insert({
        'buyer_id': currentUserId,
        'farmer_id': crop.farmerId,
        'crop_id': crop.id,
      })
      .select('id')
      .single();
    
    // Open new conversation
    context.push('/chat/${newConv['id']}');
  }
}
```

**Increment View Count:**
```dart
// Call on screen load (only once per session)
Future<void> incrementViewCount(String cropId) async {
  await supabase.rpc('increment_crop_view', params: {'crop_uuid': cropId});
}
```

---

## 📱 SCREEN 3: SAVED CROPS SCREEN

### **UI Layout:**

```
┌──────────────────────────────┐
│  [<] Saved Crops             │ ← AppBar
├──────────────────────────────┤
│                              │
│  12 saved crops              │ ← Count
│                              │
│  ┌────────┐  ┌────────┐     │
│  │ Crop 1 │  │ Crop 2 │     │
│  │ [SOLD] │  │        │     │ ← Status badge
│  │   [X]  │  │   [X]  │     │ ← Remove button
│  └────────┘  └────────┘     │
│                              │
│  [Same grid as HomeScreen]   │
│                              │
└──────────────────────────────┘
```

### **Components:**

- Same crop grid as HomeScreen
- Status badges (Available, Sold, Expired)
- Remove button (X) instead of save heart
- Empty state: "No saved crops yet"

### **Data Flow:**

```dart
// Fetch saved crops
final savedCropsProvider = FutureProvider.autoDispose<List<Crop>>((ref) async {
  final data = await supabase
    .from('saved_crops')
    .select('crop:crops(*, farmer:profiles!farmer_id(*))')
    .eq('user_id', currentUserId);
  
  return data.map((item) => Crop.fromJson(item['crop'])).toList();
});
```

---

## 🔍 SEARCH & FILTER

### **Search Implementation:**

```dart
// Debounced search
Timer? _searchDebounce;

void onSearchChanged(String query) {
  _searchDebounce?.cancel();
  _searchDebounce = Timer(Duration(milliseconds: 300), () {
    setState(() => _searchQuery = query);
    fetchCrops();
  });
}

// Supabase search query
Future<List<Crop>> searchCrops(String query) async {
  final data = await supabase
    .from('crops')
    .select('*, profiles!farmer_id(*)')
    .eq('status', 'available')
    .or('crop_name.ilike.%$query%,description.ilike.%$query%')
    .order('created_at', ascending: false);
  
  return data.map((json) => Crop.fromJson(json)).toList();
}
```

### **Filter Bottom Sheet:**

```dart
showModalBottomSheet(
  context: context,
  builder: (context) => FilterSheet(
    initialFilters: currentFilters,
    onApply: (filters) {
      setState(() => _filters = filters);
      fetchCrops();
    },
  ),
);
```

**Filter Options:**
1. **County:** Dropdown (47 + "All")
2. **Category:** Chips (8 + "All")
3. **Price Range:** RangeSlider (0 - 10,000)
4. **Sort By:** Radio buttons (Newest, Price↑, Price↓)

---

## 💾 CACHING STRATEGY

### **Cache Levels:**

1. **Memory Cache** (Riverpod state)
   - Last fetched crops
   - Valid for 5 minutes

2. **Disk Cache** (Hive)
   - Recent crops (last 100)
   - Images (CachedNetworkImage)

3. **Offline Support**
   - Show cached crops if no internet
   - Display "Offline" banner
   - Queue actions (save, unsave)

```dart
// Cache provider
final cropsCacheProvider = Provider<CropsCache>((ref) {
  return CropsCache();
});

class CropsCache {
  final _box = Hive.box<CropDto>('crops');
  
  Future<void> saveCrops(List<Crop> crops) async {
    final dtos = crops.map((c) => CropDto.fromEntity(c)).toList();
    await _box.putAll(Map.fromEntries(
      dtos.map((dto) => MapEntry(dto.id, dto)),
    ));
  }
  
  List<Crop> getCachedCrops() {
    return _box.values.map((dto) => dto.toEntity()).toList();
  }
}
```

---

## ✅ SUCCESS CRITERIA

At the end of Phase 4:

✅ Users can browse available crops  
✅ Grid layout displays correctly  
✅ Search works (real-time, debounced)  
✅ County filter works (dropdown)  
✅ Category chips filter crops  
✅ Users can save/unsave crops  
✅ Crop detail shows all information  
✅ Contact seller creates conversation  
✅ Saved crops screen displays bookmarks  
✅ Pull-to-refresh works  
✅ Pagination loads more crops  
✅ Loading states show (shimmer)  
✅ Empty states display  
✅ Images cache and load fast  

---

## 📊 PHASE 4 DELIVERABLES

**Screens:**
- ✅ HomeScreen (browse grid)
- ✅ CropDetailScreen (full info)
- ✅ SavedCropsScreen (bookmarks)

**Features:**
- ✅ Real-time search
- ✅ County filtering (dropdown)
- ✅ Category filtering (chips)
- ✅ Save/unsave toggle
- ✅ Contact seller
- ✅ Increment view count

**UI Components:**
- ✅ CropCard widget
- ✅ SearchBar widget
- ✅ FilterSheet widget
- ✅ CategoryChip widget
- ✅ CountyDropdown widget

**State Management:**
- ✅ cropsProvider
- ✅ savedCropsProvider
- ✅ cropDetailProvider
- ✅ Caching logic

---

## 🚀 NEXT STEPS

**Phase 4 Complete!** Browse & Discovery working.

**Ready for Phase 5:**
→ Listing Management (Farmers)
→ Add/Edit/Delete crops
→ Image upload
→ My Listings dashboard

---

**Status:** ✅ ENHANCED & APPROVED  
**Location:** County dropdowns (No GPS!)  
**UI:** Grid layout + staggered  
**Performance:** Cached + optimized  
**Quality:** Production-ready  

**Let's build!** 🚀
