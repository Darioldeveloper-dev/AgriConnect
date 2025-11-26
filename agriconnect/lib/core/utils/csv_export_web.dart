import 'dart:html' as html;
import 'dart:convert';

/// Web-specific CSV download implementation
void downloadCsvWeb(String csvString, String filename) {
  final bytes = utf8.encode(csvString);
  final blob = html.Blob([bytes], 'text/csv;charset=utf-8');
  final url = html.Url.createObjectUrlFromBlob(blob);
  
  final anchor = html.AnchorElement(href: url)
    ..setAttribute('download', filename)
    ..click();
  
  html.Url.revokeObjectUrl(url);
}
