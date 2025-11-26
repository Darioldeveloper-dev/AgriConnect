/// Admin dashboard statistics
class AdminStats {
  final int totalUsers;
  final int newUsers30d;
  final int activeListings;
  final int newListings7d;
  final int pendingReports;
  final int reports24h;
  final int totalActions;

  const AdminStats({
    required this.totalUsers,
    required this.newUsers30d,
    required this.activeListings,
    required this.newListings7d,
    required this.pendingReports,
    required this.reports24h,
    required this.totalActions,
  });

  factory AdminStats.fromJson(Map<String, dynamic> json) {
    return AdminStats(
      totalUsers: json['total_users'] as int? ?? 0,
      newUsers30d: json['new_users_30d'] as int? ?? 0,
      activeListings: json['active_listings'] as int? ?? 0,
      newListings7d: json['new_listings_7d'] as int? ?? 0,
      pendingReports: json['pending_reports'] as int? ?? 0,
      reports24h: json['reports_24h'] as int? ?? 0,
      totalActions: json['total_actions'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'total_users': totalUsers,
      'new_users_30d': newUsers30d,
      'active_listings': activeListings,
      'new_listings_7d': newListings7d,
      'pending_reports': pendingReports,
      'reports_24h': reports24h,
      'total_actions': totalActions,
    };
  }
}

/// Analytics data for charts
class AdminAnalytics {
  final List<DailyMetric> userRegistrations;
  final List<DailyMetric> listingsCreated;
  final List<CategoryMetric> topCategories;
  final List<FarmerMetric> topFarmers;

  const AdminAnalytics({
    required this.userRegistrations,
    required this.listingsCreated,
    required this.topCategories,
    required this.topFarmers,
  });
}

class DailyMetric {
  final DateTime date;
  final int count;

  const DailyMetric({
    required this.date,
    required this.count,
  });
}

class CategoryMetric {
  final String category;
  final int listingsCount;
  final double totalSales;
  final double avgPrice;

  const CategoryMetric({
    required this.category,
    required this.listingsCount,
    required this.totalSales,
    required this.avgPrice,
  });
}

class FarmerMetric {
  final String farmerId;
  final String farmerName;
  final String? avatarUrl;
  final int totalSales;
  final double rating;

  const FarmerMetric({
    required this.farmerId,
    required this.farmerName,
    this.avatarUrl,
    required this.totalSales,
    required this.rating,
  });
}
