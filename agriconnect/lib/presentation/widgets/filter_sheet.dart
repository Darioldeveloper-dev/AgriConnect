import 'package:flutter/material.dart';
import '../../core/constants/crop_categories.dart';
import '../../core/constants/kenya_counties.dart';
import '../../core/utils/currency_formatter.dart';
import '../../domain/entities/crop.dart';
import '../../domain/entities/crop_filters.dart';

/// Filter bottom sheet for crop browsing
class FilterSheet extends StatefulWidget {
  final CropFilters initialFilters;
  final Function(CropFilters) onApply;

  const FilterSheet({
    super.key,
    required this.initialFilters,
    required this.onApply,
  });

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late String? _selectedCounty;
  late CropCategory? _selectedCategory;
  late double _minPrice;
  late double _maxPrice;
  late CropSortBy _sortBy;

  @override
  void initState() {
    super.initState();
    _selectedCounty = widget.initialFilters.county;
    _selectedCategory = widget.initialFilters.category;
    _minPrice = widget.initialFilters.minPrice ?? 0;
    _maxPrice = widget.initialFilters.maxPrice ?? 10000;
    _sortBy = widget.initialFilters.sortBy;
  }

  void _applyFilters() {
    final filters = CropFilters(
      searchQuery: widget.initialFilters.searchQuery,
      county: _selectedCounty,
      category: _selectedCategory,
      minPrice: _minPrice > 0 ? _minPrice : null,
      maxPrice: _maxPrice < 10000 ? _maxPrice : null,
      sortBy: _sortBy,
    );
    widget.onApply(filters);
    Navigator.pop(context);
  }

  void _clearFilters() {
    setState(() {
      _selectedCounty = null;
      _selectedCategory = null;
      _minPrice = 0;
      _maxPrice = 10000;
      _sortBy = CropSortBy.newest;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Header - Fixed at top
          Container(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: Colors.grey[200]!),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Filter Crops',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                TextButton(
                  onPressed: _clearFilters,
                  child: const Text('Clear All'),
                ),
              ],
            ),
          ),

          // Scrollable content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

          // County Dropdown
          Text(
            'County',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _selectedCounty,
                    decoration: const InputDecoration(
                      hintText: 'All Counties',
                      prefixIcon: Icon(Icons.location_on),
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                    ),
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem<String>(
                        value: null,
                        child: Text('All Counties'),
                      ),
                      ...KenyaCounties.all.map((county) {
                        return DropdownMenuItem<String>(
                          value: county,
                          child: Text(county),
                        );
                      }),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _selectedCounty = value;
                      });
                    },
                  ),
                  const SizedBox(height: 24),

                  // Category Filter
                  Text(
                    'Category',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      // All categories chip
                      FilterChip(
                        label: const Text('All'),
                        selected: _selectedCategory == null,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() {
                              _selectedCategory = null;
                            });
                          }
                        },
                      ),
                      // Category chips
                      ...CropCategories.all.map((category) {
                        return FilterChip(
                          label: Text(
                            '${CropCategories.getIcon(category)} ${category.displayName}',
                          ),
                          selected: _selectedCategory == category,
                          onSelected: (selected) {
                            setState(() {
                              _selectedCategory = selected ? category : null;
                            });
                          },
                        );
                      }),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Price Range
                  Text(
                    'Price Range',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 8),
                  RangeSlider(
                    values: RangeValues(_minPrice, _maxPrice),
                    min: 0,
                    max: 10000,
                    divisions: 100,
                    labels: RangeLabels(
                      CurrencyFormatter.formatCompact(_minPrice),
                      CurrencyFormatter.formatCompact(_maxPrice),
                    ),
                    onChanged: (values) {
                      setState(() {
                        _minPrice = values.start;
                        _maxPrice = values.end;
                      });
                    },
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(CurrencyFormatter.formatCompact(_minPrice), style: TextStyle(fontSize: 14, color: Colors.grey[700])),
                      Text(CurrencyFormatter.formatCompact(_maxPrice), style: TextStyle(fontSize: 14, color: Colors.grey[700])),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Sort By
                  Text(
                    'Sort By',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 8),
                  ...CropSortBy.values.map((sortOption) {
                    return RadioListTile<CropSortBy>(
                      title: Text(sortOption.displayName),
                      value: sortOption,
                      groupValue: _sortBy,
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _sortBy = value;
                          });
                        }
                      },
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                    );
                  }),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),

          // Apply and Reset Buttons - Fixed at bottom
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      _clearFilters();
                      _applyFilters(); // Apply cleared filters immediately
                    },
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 50),
                    ),
                    child: const Text('Reset', style: TextStyle(fontSize: 16)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _applyFilters,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 50),
                    ),
                    child: const Text('Apply Filters', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
