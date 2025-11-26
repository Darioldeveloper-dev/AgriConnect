/// Stub for platforms that don't support CSV download
void downloadCsvWeb(String csvString, String filename) {
  throw UnsupportedError('CSV download is not supported on this platform');
}
