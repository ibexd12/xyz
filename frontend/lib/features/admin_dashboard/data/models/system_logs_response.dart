/// System Log Item Model
class SystemLogItem {
  final String id;
  final int level; // 0 = Info, 1 = Warning, 2 = Error, 3 = Critical
  final int category; // 0 = Auth, 1 = Content, 2 = System
  final String message;
  final String? userId;
  final String? userName;
  final String? ipAddress;
  final DateTime timestamp;
  final String? stackTrace;
  final Map<String, dynamic>? metadata;

  SystemLogItem({
    required this.id,
    required this.level,
    required this.category,
    required this.message,
    this.userId,
    this.userName,
    this.ipAddress,
    required this.timestamp,
    this.stackTrace,
    this.metadata,
  });

  factory SystemLogItem.fromJson(Map<String, dynamic> json) {
    return SystemLogItem(
      id: json['id'] as String,
      level: json['level'] as int,
      category: json['category'] as int,
      message: json['message'] as String,
      userId: json['userId'] as String?,
      userName: json['userName'] as String?,
      ipAddress: json['ipAddress'] as String?,
      timestamp: DateTime.parse(json['timestamp'] as String),
      stackTrace: json['stackTrace'] as String?,
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'level': level,
      'category': category,
      'message': message,
      'userId': userId,
      'userName': userName,
      'ipAddress': ipAddress,
      'timestamp': timestamp.toIso8601String(),
      'stackTrace': stackTrace,
      'metadata': metadata,
    };
  }

  String get levelString {
    switch (level) {
      case 0:
        return 'Info';
      case 1:
        return 'Warning';
      case 2:
        return 'Error';
      case 3:
        return 'Critical';
      default:
        return 'Unknown';
    }
  }

  String get categoryString {
    switch (category) {
      case 0:
        return 'Auth';
      case 1:
        return 'Content';
      case 2:
        return 'System';
      default:
        return 'Unknown';
    }
  }
}

/// System Logs Response with pagination
class SystemLogsResponse {
  final List<SystemLogItem> logs;
  final int total;
  final int page;
  final int pageSize;
  final int totalPages;

  SystemLogsResponse({
    required this.logs,
    required this.total,
    required this.page,
    required this.pageSize,
    required this.totalPages,
  });

  factory SystemLogsResponse.fromJson(Map<String, dynamic> json) {
    return SystemLogsResponse(
      logs: (json['logs'] as List<dynamic>)
          .map((item) => SystemLogItem.fromJson(item as Map<String, dynamic>))
          .toList(),
      total: json['total'] as int,
      page: json['page'] as int,
      pageSize: json['pageSize'] as int,
      totalPages: json['totalPages'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'logs': logs.map((item) => item.toJson()).toList(),
      'total': total,
      'page': page,
      'pageSize': pageSize,
      'totalPages': totalPages,
    };
  }
}
