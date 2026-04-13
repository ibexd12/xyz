class PersistentTransferRecord {
  final DateTime timestamp;
  final String fromPeerId;
  final String toPeerId;
  final int chunkIndex;
  final int chunkSize;
  final int durationMs;
  final bool success;

  PersistentTransferRecord({
    required this.timestamp,
    required this.fromPeerId,
    required this.toPeerId,
    required this.chunkIndex,
    required this.chunkSize,
    required this.durationMs,
    required this.success,
  });

  factory PersistentTransferRecord.fromJson(Map<String, dynamic> json) {
    return PersistentTransferRecord(
      timestamp:
          DateTime.tryParse(json['timestamp']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      fromPeerId: json['fromPeerId']?.toString() ?? '',
      toPeerId: json['toPeerId']?.toString() ?? '',
      chunkIndex: _asInt(json['chunkIndex']),
      chunkSize: _asInt(json['chunkSize']),
      durationMs: _asInt(json['durationMs']),
      success: json['success'] == true,
    );
  }
}

class PersistentPeerLogEntry {
  final String peerId;
  final String userId;
  final String userName;
  final String ipAddress;
  final int port;
  final String roomId;
  final String videoId;
  final DateTime connectedAt;
  final DateTime? disconnectedAt;
  final int bytesTransferred;
  final int chunksShared;
  final int chunksReceived;
  final String connectionType;
  final String status;
  final String? deviceInfo;
  final Map<String, dynamic> metadata;
  final List<PersistentTransferRecord> transfers;

  PersistentPeerLogEntry({
    required this.peerId,
    required this.userId,
    required this.userName,
    required this.ipAddress,
    required this.port,
    required this.roomId,
    required this.videoId,
    required this.connectedAt,
    this.disconnectedAt,
    required this.bytesTransferred,
    required this.chunksShared,
    required this.chunksReceived,
    required this.connectionType,
    required this.status,
    this.deviceInfo,
    required this.metadata,
    required this.transfers,
  });

  factory PersistentPeerLogEntry.fromJson(Map<String, dynamic> json) {
    return PersistentPeerLogEntry(
      peerId: json['peerId']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      userName: json['userName']?.toString() ?? '',
      ipAddress: json['ipAddress']?.toString() ?? '',
      port: _asInt(json['port']),
      roomId: json['roomId']?.toString() ?? '',
      videoId: json['videoId']?.toString() ?? '',
      connectedAt:
          DateTime.tryParse(json['connectedAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      disconnectedAt: json['disconnectedAt'] != null
          ? DateTime.tryParse(json['disconnectedAt'].toString())
          : null,
      bytesTransferred: _asInt(json['bytesTransferred']),
      chunksShared: _asInt(json['chunksShared']),
      chunksReceived: _asInt(json['chunksReceived']),
      connectionType: json['connectionType']?.toString() ?? 'Unknown',
      status: json['status']?.toString() ?? 'Unknown',
      deviceInfo: json['deviceInfo']?.toString(),
      metadata: _asMap(json['metadata']),
      transfers: _asList(
        json['transfers'],
      ).map((item) => PersistentTransferRecord.fromJson(_asMap(item))).toList(),
    );
  }

  String get bytesTransferredFormatted {
    if (bytesTransferred < 1024) return '$bytesTransferred B';
    if (bytesTransferred < 1024 * 1024) {
      return '${(bytesTransferred / 1024).toStringAsFixed(1)} KB';
    }
    if (bytesTransferred < 1024 * 1024 * 1024) {
      return '${(bytesTransferred / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytesTransferred / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}

class PersistentActivePeersResponse {
  final int count;
  final List<PersistentPeerLogEntry> peers;

  PersistentActivePeersResponse({required this.count, required this.peers});

  factory PersistentActivePeersResponse.fromJson(Map<String, dynamic> json) {
    return PersistentActivePeersResponse(
      count: _asInt(json['count']),
      peers: _asList(
        json['peers'],
      ).map((item) => PersistentPeerLogEntry.fromJson(_asMap(item))).toList(),
    );
  }
}

class PersistentPeerLogsResponse {
  final String? date;
  final String? startDate;
  final String? endDate;
  final int count;
  final List<PersistentPeerLogEntry> logs;

  PersistentPeerLogsResponse({
    this.date,
    this.startDate,
    this.endDate,
    required this.count,
    required this.logs,
  });

  factory PersistentPeerLogsResponse.fromJson(Map<String, dynamic> json) {
    return PersistentPeerLogsResponse(
      date: json['date']?.toString(),
      startDate: json['startDate']?.toString(),
      endDate: json['endDate']?.toString(),
      count: _asInt(json['count']),
      logs: _asList(
        json['logs'],
      ).map((item) => PersistentPeerLogEntry.fromJson(_asMap(item))).toList(),
    );
  }
}

class PersistentPeerStatsResponse {
  final String startDate;
  final String endDate;
  final int totalPeers;
  final int totalConnections;
  final int totalBytesTransferred;
  final int totalChunksShared;
  final double averageSessionDuration;

  PersistentPeerStatsResponse({
    required this.startDate,
    required this.endDate,
    required this.totalPeers,
    required this.totalConnections,
    required this.totalBytesTransferred,
    required this.totalChunksShared,
    required this.averageSessionDuration,
  });

  factory PersistentPeerStatsResponse.fromJson(Map<String, dynamic> json) {
    return PersistentPeerStatsResponse(
      startDate: json['startDate']?.toString() ?? '',
      endDate: json['endDate']?.toString() ?? '',
      totalPeers: _asInt(json['totalPeers']),
      totalConnections: _asInt(json['totalConnections']),
      totalBytesTransferred: _asInt(json['totalBytesTransferred']),
      totalChunksShared: _asInt(json['totalChunksShared']),
      averageSessionDuration: _asDouble(json['averageSessionDuration']),
    );
  }

  String get totalBytesTransferredFormatted {
    if (totalBytesTransferred < 1024) return '$totalBytesTransferred B';
    if (totalBytesTransferred < 1024 * 1024) {
      return '${(totalBytesTransferred / 1024).toStringAsFixed(1)} KB';
    }
    if (totalBytesTransferred < 1024 * 1024 * 1024) {
      return '${(totalBytesTransferred / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(totalBytesTransferred / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}

int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

double _asDouble(dynamic value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

Map<String, dynamic> _asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, item) => MapEntry(key.toString(), item));
  }
  return <String, dynamic>{};
}

List<dynamic> _asList(dynamic value) {
  if (value is List) return value;
  return const <dynamic>[];
}
