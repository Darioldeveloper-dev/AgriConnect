/// Response time data for a user (farmer/seller)
/// Shows how quickly they respond to buyer messages
class ResponseTimeData {
  final double? avgResponseSeconds;
  final String responseLabel; // "within an hour", "within a day", etc.
  final int totalResponses;

  const ResponseTimeData({
    this.avgResponseSeconds,
    required this.responseLabel,
    required this.totalResponses,
  });

  factory ResponseTimeData.fromJson(Map<String, dynamic> json) {
    return ResponseTimeData(
      avgResponseSeconds: json['avg_response_seconds'] != null 
          ? (json['avg_response_seconds'] as num).toDouble() 
          : null,
      responseLabel: json['response_label'] as String,
      totalResponses: json['total_responses'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'avg_response_seconds': avgResponseSeconds,
      'response_label': responseLabel,
      'total_responses': totalResponses,
    };
  }

  /// Check if user has response time data
  bool get hasData => totalResponses > 0;

  @override
  String toString() {
    return 'ResponseTimeData(avgSeconds: $avgResponseSeconds, label: $responseLabel, responses: $totalResponses)';
  }
}
