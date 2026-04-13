/// Content Item Model
class ContentItem {
  final String id;
  final String title;
  final String? description;
  final String uploaderId;
  final String? uploaderName;
  final int status; // 0 = Pending, 1 = Approved, 2 = Rejected
  final int views;
  final int likes;
  final DateTime createdAt;
  final DateTime? approvedAt;
  final String? rejectionReason;
  final String? thumbnailUrl;
  final String? fileUrl;
  final int fileSize;
  final String? fileType;

  ContentItem({
    required this.id,
    required this.title,
    this.description,
    required this.uploaderId,
    this.uploaderName,
    required this.status,
    required this.views,
    required this.likes,
    required this.createdAt,
    this.approvedAt,
    this.rejectionReason,
    this.thumbnailUrl,
    this.fileUrl,
    required this.fileSize,
    this.fileType,
  });

  factory ContentItem.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? json['_id'] ?? json['videoId'] ?? json['Id'])?.toString() ?? '';
    final title = (json['title'] ?? json['name'] ?? 'Untitled')?.toString() ?? 'Untitled';
    final uploaderId = (json['uploaderId'] ?? json['uploadedBy'] ?? json['userId'] ?? '')?.toString() ?? '';
    final uploaderName = json['uploaderName']?.toString();
    final createdAtStr = json['createdAt']?.toString();
    final approvedAtStr = json['approvedAt']?.toString();
    final statusRaw = json['status'];
    final transcoding = (json['transcodingStatus'] as num?)?.toInt();
    int status;
    if (transcoding != null) {
      // Map transcoding status to content status
      // 3 = Completed -> Approved, 4 = Failed -> Rejected, else Pending
      status = transcoding == 3 ? 1 : (transcoding == 4 ? 2 : 0);
    } else if (statusRaw is int) {
      status = statusRaw;
    } else if (statusRaw is String) {
      final s = statusRaw.toLowerCase();
      status = s == 'approved' ? 1 : (s == 'rejected' ? 2 : 0);
    } else if (approvedAtStr != null && approvedAtStr.isNotEmpty) {
      status = 1;
    } else {
      status = 0;
    }
    final views = (json['views'] as num?)?.toInt() ?? 0;
    final likes = (json['likes'] as num?)?.toInt() ?? 0;
    final createdAt = createdAtStr != null && createdAtStr.isNotEmpty
        ? DateTime.parse(createdAtStr)
        : DateTime.now();
    final approvedAt = approvedAtStr != null && approvedAtStr.isNotEmpty
        ? DateTime.parse(approvedAtStr)
        : null;
    final rejectionReason = json['rejectionReason']?.toString();
    final thumbnailUrl = (json['thumbnailUrl'] ?? json['thumbnail'])?.toString();
    final fileUrl = (json['fileUrl'] ?? json['url'])?.toString();
    final fileSize = (json['fileSize'] as num?)?.toInt() ?? (json['size'] as num?)?.toInt() ?? 0;
    final fileType = (json['fileType'] ?? json['category'] ?? json['type'])?.toString();

    return ContentItem(
      id: id,
      title: title,
      description: json['description']?.toString(),
      uploaderId: uploaderId,
      uploaderName: uploaderName,
      status: status,
      views: views,
      likes: likes,
      createdAt: createdAt,
      approvedAt: approvedAt,
      rejectionReason: rejectionReason,
      thumbnailUrl: thumbnailUrl,
      fileUrl: fileUrl,
      fileSize: fileSize,
      fileType: fileType,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'uploaderId': uploaderId,
      'uploaderName': uploaderName,
      'status': status,
      'views': views,
      'likes': likes,
      'createdAt': createdAt.toIso8601String(),
      'approvedAt': approvedAt?.toIso8601String(),
      'rejectionReason': rejectionReason,
      'thumbnailUrl': thumbnailUrl,
      'fileUrl': fileUrl,
      'fileSize': fileSize,
      'fileType': fileType,
    };
  }

  String get statusString {
    switch (status) {
      case 0:
        return 'Pending';
      case 1:
        return 'Approved';
      case 2:
        return 'Rejected';
      default:
        return 'Unknown';
    }
  }

  String get fileSizeFormatted {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1024 * 1024)
      return '${(fileSize / 1024).toStringAsFixed(2)} KB';
    if (fileSize < 1024 * 1024 * 1024)
      return '${(fileSize / (1024 * 1024)).toStringAsFixed(2)} MB';
    return '${(fileSize / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}
