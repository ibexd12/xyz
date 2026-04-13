import 'package:json_annotation/json_annotation.dart';

part 'hls_video_info.g.dart';

/// Model for HLS video information from backend
@JsonSerializable()
class HLSVideoInfo {
  final String videoId;
  final String title;
  final bool isHLSEnabled;
  final String transcodingStatus;
  final int transcodingProgress;
  final String? masterPlaylistUrl;
  final List<QualityOption> availableQualities;
  final int? totalSizeBytes;
  final DateTime? transcodingCompletedAt;
  final TranscodingJobInfo? job;

  HLSVideoInfo({
    required this.videoId,
    required this.title,
    required this.isHLSEnabled,
    required this.transcodingStatus,
    required this.transcodingProgress,
    this.masterPlaylistUrl,
    required this.availableQualities,
    this.totalSizeBytes,
    this.transcodingCompletedAt,
    this.job,
  });

  factory HLSVideoInfo.fromJson(Map<String, dynamic> json) =>
      _$HLSVideoInfoFromJson(json);

  Map<String, dynamic> toJson() => _$HLSVideoInfoToJson(this);

  bool get isTranscodingComplete =>
      transcodingStatus == 'Completed' || transcodingStatus == 'PartiallyCompleted';

  bool get isTranscodingInProgress =>
      transcodingStatus == 'Pending' || transcodingStatus == 'InProgress';

  bool get isTranscodingFailed => transcodingStatus == 'Failed';

  bool get canPlayHLS => isHLSEnabled && masterPlaylistUrl != null;
}

/// Model for quality variant information
@JsonSerializable()
class QualityOption {
  final String resolution;
  final int bitrate;
  final String? bitrateKbps;
  final String playlistUrl;
  final int sizeBytes;
  final double? sizeMB;

  QualityOption({
    required this.resolution,
    required this.bitrate,
    this.bitrateKbps,
    required this.playlistUrl,
    required this.sizeBytes,
    this.sizeMB,
  });

  factory QualityOption.fromJson(Map<String, dynamic> json) =>
      _$QualityOptionFromJson(json);

  Map<String, dynamic> toJson() => _$QualityOptionToJson(this);

  String get displayName => resolution;

  String get displayBitrate => bitrateKbps ?? '$bitrate kbps';

  String get displaySize {
    if (sizeMB != null) {
      return '${sizeMB!.toStringAsFixed(2)} MB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  // Quality priority for auto-selection (higher is better)
  int get priority {
    switch (resolution) {
      case '1080p':
        return 4;
      case '720p':
        return 3;
      case '480p':
        return 2;
      case '360p':
        return 1;
      default:
        return 0;
    }
  }
}

/// Model for transcoding job information
@JsonSerializable()
class TranscodingJobInfo {
  final String jobId;
  final String status;
  final int progress;
  final DateTime queuedAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final String? errorMessage;
  final int retryCount;
  final List<String> completedQualities;
  final List<String> failedQualities;

  TranscodingJobInfo({
    required this.jobId,
    required this.status,
    required this.progress,
    required this.queuedAt,
    this.startedAt,
    this.completedAt,
    this.errorMessage,
    required this.retryCount,
    required this.completedQualities,
    required this.failedQualities,
  });

  factory TranscodingJobInfo.fromJson(Map<String, dynamic> json) =>
      _$TranscodingJobInfoFromJson(json);

  Map<String, dynamic> toJson() => _$TranscodingJobInfoToJson(this);

  Duration? get processingDuration {
    if (startedAt != null && completedAt != null) {
      return completedAt!.difference(startedAt!);
    }
    return null;
  }

  Duration? get queueDuration {
    if (startedAt != null) {
      return startedAt!.difference(queuedAt);
    }
    return null;
  }
}

/// Model for HLS playlist response
@JsonSerializable()
class HLSPlaylistResponse {
  final String videoId;
  final bool isHLSAvailable;
  final bool? transcodingInProgress;
  final int? transcodingProgress;
  final String? message;
  final String? masterPlaylistUrl;
  final String? fallbackUrl;
  final List<String>? availableQualities;

  HLSPlaylistResponse({
    required this.videoId,
    required this.isHLSAvailable,
    this.transcodingInProgress,
    this.transcodingProgress,
    this.message,
    this.masterPlaylistUrl,
    this.fallbackUrl,
    this.availableQualities,
  });

  factory HLSPlaylistResponse.fromJson(Map<String, dynamic> json) =>
      _$HLSPlaylistResponseFromJson(json);

  Map<String, dynamic> toJson() => _$HLSPlaylistResponseToJson(this);

  String get videoUrl => masterPlaylistUrl ?? fallbackUrl ?? '';

  bool get shouldUseHLS => isHLSAvailable && masterPlaylistUrl != null;
}

/// Enum for transcoding status
enum TranscodingStatus {
  notStarted,
  pending,
  inProgress,
  completed,
  failed,
  partiallyCompleted,
}

extension TranscodingStatusExtension on TranscodingStatus {
  String get displayName {
    switch (this) {
      case TranscodingStatus.notStarted:
        return 'Not Started';
      case TranscodingStatus.pending:
        return 'Pending';
      case TranscodingStatus.inProgress:
        return 'In Progress';
      case TranscodingStatus.completed:
        return 'Completed';
      case TranscodingStatus.failed:
        return 'Failed';
      case TranscodingStatus.partiallyCompleted:
        return 'Partially Completed';
    }
  }

  static TranscodingStatus fromString(String status) {
    switch (status.toLowerCase()) {
      case 'notstarted':
        return TranscodingStatus.notStarted;
      case 'pending':
        return TranscodingStatus.pending;
      case 'inprogress':
        return TranscodingStatus.inProgress;
      case 'completed':
        return TranscodingStatus.completed;
      case 'failed':
        return TranscodingStatus.failed;
      case 'partiallycompleted':
        return TranscodingStatus.partiallyCompleted;
      default:
        return TranscodingStatus.notStarted;
    }
  }
}
