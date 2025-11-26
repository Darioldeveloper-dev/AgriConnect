/// Location helper using Kenya's geographic knowledge
/// Provides approximate distance/proximity without GPS
/// Based on county adjacency and major town locations
class LocationHelper {
  // Major towns with their counties (for subcounty matching)
  static const Map<String, String> _majorTowns = {
    // Nairobi
    'Nairobi': 'Nairobi',
    'Westlands': 'Nairobi',
    'Kasarani': 'Nairobi',
    'Embakasi': 'Nairobi',
    'Dagoretti': 'Nairobi',
    
    // Central Kenya
    'Thika': 'Kiambu',
    'Kiambu': 'Kiambu',
    'Ruiru': 'Kiambu',
    'Limuru': 'Kiambu',
    'Kikuyu': 'Kiambu',
    'Nyeri': 'Nyeri',
    'Karatina': 'Nyeri',
    'Murang\'a': 'Murang\'a',
    'Nanyuki': 'Laikipia',
    
    // Coast
    'Mombasa': 'Mombasa',
    'Kilifi': 'Kilifi',
    'Malindi': 'Kilifi',
    'Kwale': 'Kwale',
    'Diani': 'Kwale',
    'Lamu': 'Lamu',
    
    // Western
    'Kisumu': 'Kisumu',
    'Kakamega': 'Kakamega',
    'Bungoma': 'Bungoma',
    'Busia': 'Busia',
    'Eldoret': 'Uasin Gishu',
    'Kitale': 'Trans Nzoia',
    
    // Rift Valley
    'Nakuru': 'Nakuru',
    'Naivasha': 'Nakuru',
    'Kericho': 'Kericho',
    'Bomet': 'Bomet',
    'Narok': 'Narok',
    
    // Eastern
    'Machakos': 'Machakos',
    'Kitui': 'Kitui',
    'Embu': 'Embu',
    'Meru': 'Meru',
  };

  // County adjacency map - which counties border each other
  // This gives us "neighboring" vs "far" classification
  static const Map<String, Set<String>> _countyNeighbors = {
    'Nairobi': {'Kiambu', 'Machakos', 'Kajiado'},
    'Kiambu': {'Nairobi', 'Murang\'a', 'Nyeri', 'Nyandarua', 'Nakuru', 'Kajiado', 'Machakos'},
    'Machakos': {'Nairobi', 'Kiambu', 'Embu', 'Kitui', 'Makueni', 'Kajiado'},
    'Kajiado': {'Nairobi', 'Kiambu', 'Machakos', 'Makueni', 'Narok', 'Nakuru'},
    
    'Mombasa': {'Kilifi', 'Kwale'},
    'Kilifi': {'Mombasa', 'Kwale', 'Tana River'},
    'Kwale': {'Mombasa', 'Kilifi', 'Taita Taveta'},
    
    'Kisumu': {'Siaya', 'Vihiga', 'Nandi', 'Kericho', 'Nyamira'},
    'Kakamega': {'Vihiga', 'Nandi', 'Bungoma', 'Busia'},
    'Bungoma': {'Kakamega', 'Busia', 'Trans Nzoia'},
    
    'Nakuru': {'Kiambu', 'Nyandarua', 'Baringo', 'Kericho', 'Narok', 'Kajiado', 'Laikipia'},
    'Uasin Gishu': {'Trans Nzoia', 'Nandi', 'Elgeyo Marakwet', 'Baringo'},
    
    'Nyeri': {'Kiambu', 'Murang\'a', 'Laikipia', 'Nyandarua', 'Kirinyaga'},
    'Murang\'a': {'Kiambu', 'Nyeri', 'Kirinyaga', 'Embu', 'Nyandarua'},
    'Embu': {'Murang\'a', 'Kirinyaga', 'Tharaka Nithi', 'Kitui', 'Machakos'},
    'Meru': {'Tharaka Nithi', 'Isiolo', 'Laikipia'},
  };

  /// Get proximity label based on counties
  /// Returns: "Nearby", "Same county", "Neighboring county", or null for far away
  static String? getProximityLabel(String userCounty, String cropCounty) {
    // Normalize county names
    final user = userCounty.trim();
    final crop = cropCounty.trim();
    
    // Same county
    if (user == crop) {
      return 'Same county';
    }
    
    // Check if counties are neighbors
    final neighbors = _countyNeighbors[user];
    if (neighbors != null && neighbors.contains(crop)) {
      return 'Neighboring county';
    }
    
    // Check if both are in the same region (close enough)
    final userRegion = _getRegion(user);
    final cropRegion = _getRegion(crop);
    if (userRegion != null && userRegion == cropRegion) {
      return 'Same region';
    }
    
    return null; // Too far to show proximity
  }

  /// Get approximate distance label
  /// Returns user-friendly distance estimate
  static String? getDistanceLabel(String userCounty, String cropCounty, {String? cropSubcounty}) {
    final proximity = getProximityLabel(userCounty, cropCounty);
    
    if (proximity == 'Same county') {
      // Check if we can get more specific with subcounty/town
      if (cropSubcounty != null && cropSubcounty.isNotEmpty) {
        final townCounty = _majorTowns[cropSubcounty];
        if (townCounty == cropCounty) {
          return 'Near $cropSubcounty';
        }
        return 'In $cropSubcounty area';
      }
      return 'In your county';
    }
    
    if (proximity == 'Neighboring county') {
      return '~50-100 km away';
    }
    
    if (proximity == 'Same region') {
      return '~100-200 km away';
    }
    
    // Different regions - give general idea
    return 'In $cropCounty county';
  }

  /// Get region for a county
  static String? _getRegion(String county) {
    // Nairobi Metro
    if (['Nairobi', 'Kiambu', 'Machakos', 'Kajiado'].contains(county)) {
      return 'Nairobi Metro';
    }
    
    // Central
    if (['Nyeri', 'Murang\'a', 'Kirinyaga', 'Nyandarua', 'Laikipia', 'Embu', 'Tharaka Nithi', 'Meru'].contains(county)) {
      return 'Central';
    }
    
    // Coast
    if (['Mombasa', 'Kilifi', 'Kwale', 'Taita Taveta', 'Lamu', 'Tana River'].contains(county)) {
      return 'Coast';
    }
    
    // Western
    if (['Kisumu', 'Siaya', 'Kakamega', 'Vihiga', 'Bungoma', 'Busia'].contains(county)) {
      return 'Western';
    }
    
    // Rift Valley
    if (['Nakuru', 'Uasin Gishu', 'Trans Nzoia', 'Nandi', 'Kericho', 'Bomet', 'Narok', 'Baringo', 'Elgeyo Marakwet', 'West Pokot', 'Samburu', 'Turkana'].contains(county)) {
      return 'Rift Valley';
    }
    
    // Eastern
    if (['Kitui', 'Makueni', 'Isiolo', 'Marsabit', 'Wajir', 'Garissa', 'Mandera'].contains(county)) {
      return 'Eastern';
    }
    
    // Nyanza
    if (['Kisii', 'Nyamira', 'Homa Bay', 'Migori'].contains(county)) {
      return 'Nyanza';
    }
    
    return null;
  }

  /// Check if location is in major agricultural area
  static bool isAgriculturalArea(String county) {
    const agriculturalCounties = {
      'Kiambu', 'Murang\'a', 'Nyeri', 'Kirinyaga', 'Embu', 'Meru',
      'Nakuru', 'Uasin Gishu', 'Trans Nzoia', 'Kericho', 'Bomet',
      'Kakamega', 'Bungoma', 'Kisumu', 'Kisii', 'Nyamira',
    };
    return agriculturalCounties.contains(county);
  }

  /// Get region emoji for visual grouping
  static String getRegionEmoji(String county) {
    final region = _getRegion(county);
    switch (region) {
      case 'Nairobi Metro':
        return '🏙️';
      case 'Central':
        return '⛰️';
      case 'Coast':
        return '🏖️';
      case 'Western':
        return '🌾';
      case 'Rift Valley':
        return '🏔️';
      case 'Eastern':
        return '🌵';
      case 'Nyanza':
        return '🌊';
      default:
        return '📍';
    }
  }

  /// Format location for display
  static String formatLocation(String county, {String? subcounty}) {
    final emoji = getRegionEmoji(county);
    if (subcounty != null && subcounty.isNotEmpty) {
      return '$emoji $subcounty, $county';
    }
    return '$emoji $county';
  }
}
