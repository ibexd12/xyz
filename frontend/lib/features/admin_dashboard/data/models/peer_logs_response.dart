/// Peer Log Item Model
class PeerLogItem {
  final String id;
  final String peerId;
  final String userId;
  final String? userName;
  final String ipAddress;
  final int port;
  final int status; // 0 = Active, 1 = Inactive, 2 = Disconnected
  final DateTime connectedAt;
  final DateTime? disconnectedAt;
  final int bytesTransferred;
  final int filesShared;
  final String? deviceInfo;
  final String? location;

  PeerLogItem({
    required this.id,
    required this.peerId,
    required this.userId,
    this.userName,
    required this.ipAddress,
    required this.port,
    required this.status,
    required this.connectedAt,
    this.disconnectedAt,
    required this.bytesTransferred,
    required this.filesShared,
    this.deviceInfo,
    this.location,
  });

  factory PeerLogItem.fromJson(Map<String, dynamic> json) {
    return PeerLogItem(
      id: json['id'] as String,
      peerId: json['peerId'] as String,
      userId: json['userId'] as String,
      userName: json['userName'] as String?,
      ipAddress: json['ipAddress'] as String,
      port: json['port'] as int,
      status: json['status'] as int,
      connectedAt: DateTime.parse(json['connectedAt'] as String),
      disconnectedAt: json['disconnectedAt'] != null
          ? DateTime.parse(json['disconnectedAt'] as String)
          : null,
      bytesTransferred: json['bytesTransferred'] as int,
      filesShared: json['filesShared'] as int,
      deviceInfo: json['deviceInfo'] as String?,
      location: json['location'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'peerId': peerId,
      'userId': userId,
      'userName': userName,
      'ipAddress': ipAddress,
      'port': port,
      'status': status,
      'connectedAt': connectedAt.toIso8601String(),
      'disconnectedAt': disconnectedAt?.toIso8601String(),
      'bytesTransferred': bytesTransferred,
      'filesShared': filesShared,
      'deviceInfo': deviceInfo,
      'location': location,
    };
  }

  String get statusString {
    switch (status) {
      case 0:
        return 'Active';
      case 1:
        return 'Inactive';
      case 2:
        return 'Disconnected';
      default:
        return 'Unknown';
    }
  }

  String get bytesTransferredFormatted {
    if (bytesTransferred < 1024) return '$bytesTransferred B';
    if (bytesTransferred < 1024 * 1024) {
      return '${(bytesTransferred / 1024).toStringAsFixed(2)} KB';
    }
    if (bytesTransferred < 1024 * 1024 * 1024) {
      return '${(bytesTransferred / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
    return '${(bytesTransferred / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}

/// Peer Logs Response with pagination
class PeerLogsResponse {
  final List<PeerLogItem> logs;
  final int total;
  final int page;
  final int pageSize;
  final int totalPages;

  PeerLogsResponse({
    required this.logs,
    required this.total,
    required this.page,
    required this.pageSize,
    required this.totalPages,
  });

  factory PeerLogsResponse.fromJson(Map<String, dynamic> json) {
    return PeerLogsResponse(
      logs: (json['logs'] as List<dynamic>)
          .map((item) => PeerLogItem.fromJson(item as Map<String, dynamic>))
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
