/// Report Statistics Model
class ReportStats {
  final int totalReports;
  final int pendingReports;
  final int resolvedReports;
  final int dismissedReports;
  final int contentReports;
  final int userReports;
  final int systemReports;

  ReportStats({
    required this.totalReports,
    required this.pendingReports,
    required this.resolvedReports,
    required this.dismissedReports,
    required this.contentReports,
    required this.userReports,
    required this.systemReports,
  });

  factory ReportStats.fromJson(Map<String, dynamic> json) {
    return ReportStats(
      totalReports: json['totalReports'] as int,
      pendingReports: json['pendingReports'] as int,
      resolvedReports: json['resolvedReports'] as int,
      dismissedReports: json['dismissedReports'] as int,
      contentReports: json['contentReports'] as int,
      userReports: json['userReports'] as int,
      systemReports: json['systemReports'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalReports': totalReports,
      'pendingReports': pendingReports,
      'resolvedReports': resolvedReports,
      'dismissedReports': dismissedReports,
      'contentReports': contentReports,
      'userReports': userReports,
      'systemReports': systemReports,
    };
  }
}
