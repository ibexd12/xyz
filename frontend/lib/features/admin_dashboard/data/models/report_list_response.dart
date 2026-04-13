import 'report_item.dart';

/// Report List Response with pagination
class ReportListResponse {
  final List<ReportItem> reports;
  final int total;
  final int page;
  final int pageSize;
  final int totalPages;

  ReportListResponse({
    required this.reports,
    required this.total,
    required this.page,
    required this.pageSize,
    required this.totalPages,
  });

  factory ReportListResponse.fromJson(Map<String, dynamic> json) {
    return ReportListResponse(
      reports: (json['reports'] as List<dynamic>)
          .map((item) => ReportItem.fromJson(item as Map<String, dynamic>))
          .toList(),
      total: json['total'] as int,
      page: json['page'] as int,
      pageSize: json['pageSize'] as int,
      totalPages: json['totalPages'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'reports': reports.map((item) => item.toJson()).toList(),
      'total': total,
      'page': page,
      'pageSize': pageSize,
      'totalPages': totalPages,
    };
  }
}
