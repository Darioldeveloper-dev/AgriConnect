import 'dart:convert';
import 'dart:io' show Platform;
import 'package:csv/csv.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
// Conditional import for web
import 'csv_export_stub.dart'
    if (dart.library.html) 'csv_export_web.dart' as platform;
import 'package:intl/intl.dart';
import '../../domain/entities/crop.dart';

/// CSV Export utility for admin listings
class CsvExport {
  /// Export listings to CSV file
  static void exportListings({
    required List<Crop> listings,
    String? filename,
  }) {
    final timestamp = DateFormat('yyyy-MM-dd_HHmmss').format(DateTime.now());
    final name = filename ?? 'AgriConnect_Listings_$timestamp.csv';
    
    // Prepare CSV data
    final List<List<dynamic>> rows = [];
    
    // Header row
    rows.add([
      'ID',
      'Crop Name',
      'Category',
      'Price (KSh)',
      'Unit',
      'Quantity Available',
      'Status',
      'Farmer Name',
      'Farmer Phone',
      'County',
      'Sub-County',
      'Description',
      'View Count',
      'Created At',
      'Updated At',
      'Expires At',
      'Image URLs',
    ]);
    
    // Data rows
    for (final crop in listings) {
      rows.add([
        crop.id,
        crop.cropName,
        crop.category.displayName,
        crop.price.toStringAsFixed(2),
        crop.unit.value,
        crop.quantityAvailable,
        crop.status.value,
        crop.farmerName ?? 'Unknown',
        crop.farmerPhone ?? 'N/A',
        crop.locationCounty,
        crop.locationSubcounty ?? 'N/A',
        _cleanDescription(crop.description ?? ''),
        crop.viewCount,
        DateFormat('yyyy-MM-dd HH:mm:ss').format(crop.createdAt),
        DateFormat('yyyy-MM-dd HH:mm:ss').format(crop.updatedAt),
        crop.expiresAt != null
            ? DateFormat('yyyy-MM-dd HH:mm:ss').format(crop.expiresAt!)
            : 'N/A',
        (crop.imageUrls ?? []).join('; '),
      ]);
    }
    
    // Convert to CSV string
    final csvString = const ListToCsvConverter().convert(rows);
    
    // Download file
    _downloadCsv(csvString, name);
  }
  
  /// Clean description text for CSV (remove newlines, quotes)
  static String _cleanDescription(String text) {
    return text
        .replaceAll('\n', ' ')
        .replaceAll('\r', '')
        .replaceAll('"', '""')
        .trim();
  }
  
  /// Trigger browser download
  static void _downloadCsv(String csvString, String filename) {
    if (kIsWeb) {
      platform.downloadCsvWeb(csvString, filename);
    } else {
      // On mobile, CSV export is not supported
      throw UnsupportedError('CSV export is only supported on web platform');
    }
  }
}
