import 'crop.dart';

/// Crop filters for search and filtering
class CropFilters {
  final String? searchQuery;
  final String? county;
  final CropCategory? category;
  final double? minPrice;
  final double? maxPrice;
  final CropSortBy sortBy;
  final int page;
  final int limit;

  const CropFilters({
    this.searchQuery,
    this.county,
    this.category,
    this.minPrice,
    this.maxPrice,
    this.sortBy = CropSortBy.newest,
    this.page = 1,
    this.limit = 20,
  });

  CropFilters copyWith({
    String? searchQuery,
    String? county,
    CropCategory? category,
    double? minPrice,
    double? maxPrice,
    CropSortBy? sortBy,
    int? page,
    int? limit,
  }) {
    return CropFilters(
      searchQuery: searchQuery ?? this.searchQuery,
      county: county ?? this.county,
      category: category ?? this.category,
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      sortBy: sortBy ?? this.sortBy,
      page: page ?? this.page,
      limit: limit ?? this.limit,
    );
  }

  bool get hasActiveFilters =>
      searchQuery != null ||
      county != null ||
      category != null ||
      minPrice != null ||
      maxPrice != null;

  int get activeFilterCount {
    int count = 0;
    if (searchQuery != null && searchQuery!.isNotEmpty) count++;
    if (county != null) count++;
    if (category != null) count++;
    if (minPrice != null || maxPrice != null) count++;
    return count;
  }

  CropFilters clearFilters() {
    return const CropFilters();
  }
}

/// Sort options for crops
enum CropSortBy {
  newest('created_at', false),
  oldest('created_at', true),
  priceLowToHigh('price', true),
  priceHighToLow('price', false);

  final String field;
  final bool ascending;

  const CropSortBy(this.field, this.ascending);

  String get displayName {
    switch (this) {
      case CropSortBy.newest:
        return 'Newest First';
      case CropSortBy.oldest:
        return 'Oldest First';
      case CropSortBy.priceLowToHigh:
        return 'Price: Low to High';
      case CropSortBy.priceHighToLow:
        return 'Price: High to Low';
    }
  }
}
