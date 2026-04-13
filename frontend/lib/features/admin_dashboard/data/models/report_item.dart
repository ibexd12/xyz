/// Report Item Model
class ReportItem {
  final String id;
  final int type; // 0 = Content, 1 = User, 2 = System
  final String reporterId;
  final String? reporterName;
  final String? targetId;
  final String? targetName;
  final String reason;
  final String? description;
  final int status; // 0 = Pending, 1 = Resolved, 2 = Dismissed
  final DateTime createdAt;
  final DateTime? resolvedAt;
  final String? resolvedBy;
  final String? resolutionNotes;
  final String? action;

  ReportItem({
    required this.id,
    required this.type,
    required this.reporterId,
    this.reporterName,
    this.targetId,
    this.targetName,
    required this.reason,
    this.description,
    required this.status,
    required this.createdAt,
    this.resolvedAt,
    this.resolvedBy,
    this.resolutionNotes,
    this.action,
  });

  factory ReportItem.fromJson(Map<String, dynamic> json) {
    return ReportItem(
      id: json['id'] as String,
      type: json['type'] as int,
      reporterId: json['reporterId'] as String,
      reporterName: json['reporterName'] as String?,
      targetId: json['targetId'] as String?,
      targetName: json['targetName'] as String?,
      reason: json['reason'] as String,
      description: json['description'] as String?,
      status: json['status'] as int,
      createdAt: DateTime.parse(json['createdAt'] as String),
      resolvedAt: json['resolvedAt'] != null
          ? DateTime.parse(json['resolvedAt'] as String)
          : null,
      resolvedBy: json['resolvedBy'] as String?,
      resolutionNotes: json['resolutionNotes'] as String?,
      action: json['action'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'reporterId': reporterId,
      'reporterName': reporterName,
      'targetId': targetId,
      'targetName': targetName,
      'reason': reason,
      'description': description,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
      'resolvedAt': resolvedAt?.toIso8601String(),
      'resolvedBy': resolvedBy,
      'resolutionNotes': resolutionNotes,
      'action': action,
    };
  }

  String get typeString {
    switch (type) {
      case 0:
        return 'Content';
      case 1:
        return 'User';
      case 2:
        return 'System';
      default:
        return 'Unknown';
    }
  }

  String get statusString {
    switch (status) {
      case 0:
        return 'Pending';
      case 1:
        return 'Resolved';
      case 2:
        return 'Dismissed';
      default:
        return 'Unknown';
    }
  }
}
