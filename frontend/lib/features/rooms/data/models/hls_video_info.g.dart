// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hls_video_info.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

HLSVideoInfo _$HLSVideoInfoFromJson(Map<String, dynamic> json) => HLSVideoInfo(
  videoId: json['videoId'] as String,
  title: json['title'] as String,
  isHLSEnabled: json['isHLSEnabled'] as bool,
  transcodingStatus: json['transcodingStatus'] as String,
  transcodingProgress: (json['transcodingProgress'] as num).toInt(),
  masterPlaylistUrl: json['masterPlaylistUrl'] as String?,
  availableQualities: (json['availableQualities'] as List<dynamic>)
      .map((e) => QualityOption.fromJson(e as Map<String, dynamic>))
      .toList(),
  totalSizeBytes: (json['totalSizeBytes'] as num?)?.toInt(),
  transcodingCompletedAt: json['transcodingCompletedAt'] == null
      ? null
      : DateTime.parse(json['transcodingCompletedAt'] as String),
  job: json['job'] == null
      ? null
      : TranscodingJobInfo.fromJson(json['job'] as Map<String, dynamic>),
);

Map<String, dynamic> _$HLSVideoInfoToJson(
  HLSVideoInfo instance,
) => <String, dynamic>{
  'videoId': instance.videoId,
  'title': instance.title,
  'isHLSEnabled': instance.isHLSEnabled,
  'transcodingStatus': instance.transcodingStatus,
  'transcodingProgress': instance.transcodingProgress,
  'masterPlaylistUrl': instance.masterPlaylistUrl,
  'availableQualities': instance.availableQualities,
  'totalSizeBytes': instance.totalSizeBytes,
  'transcodingCompletedAt': instance.transcodingCompletedAt?.toIso8601String(),
  'job': instance.job,
};

QualityOption _$QualityOptionFromJson(Map<String, dynamic> json) =>
    QualityOption(
      resolution: json['resolution'] as String,
      bitrate: (json['bitrate'] as num).toInt(),
      bitrateKbps: json['bitrateKbps'] as String?,
      playlistUrl: json['playlistUrl'] as String,
      sizeBytes: (json['sizeBytes'] as num).toInt(),
      sizeMB: (json['sizeMB'] as num?)?.toDouble(),
    );

Map<String, dynamic> _$QualityOptionToJson(QualityOption instance) =>
    <String, dynamic>{
      'resolution': instance.resolution,
      'bitrate': instance.bitrate,
      'bitrateKbps': instance.bitrateKbps,
      'playlistUrl': instance.playlistUrl,
      'sizeBytes': instance.sizeBytes,
      'sizeMB': instance.sizeMB,
    };

TranscodingJobInfo _$TranscodingJobInfoFromJson(Map<String, dynamic> json) =>
    TranscodingJobInfo(
      jobId: json['jobId'] as String,
      status: json['status'] as String,
      progress: (json['progress'] as num).toInt(),
      queuedAt: DateTime.parse(json['queuedAt'] as String),
      startedAt: json['startedAt'] == null
          ? null
          : DateTime.parse(json['startedAt'] as String),
      completedAt: json['completedAt'] == null
          ? null
          : DateTime.parse(json['completedAt'] as String),
      errorMessage: json['errorMessage'] as String?,
      retryCount: (json['retryCount'] as num).toInt(),
      completedQualities: (json['completedQualities'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
      failedQualities: (json['failedQualities'] as List<dynamic>)
          .map((e) => e as String)
          .toList(),
    );

Map<String, dynamic> _$TranscodingJobInfoToJson(TranscodingJobInfo instance) =>
    <String, dynamic>{
      'jobId': instance.jobId,
      'status': instance.status,
      'progress': instance.progress,
      'queuedAt': instance.queuedAt.toIso8601String(),
      'startedAt': instance.startedAt?.toIso8601String(),
      'completedAt': instance.completedAt?.toIso8601String(),
      'errorMessage': instance.errorMessage,
      'retryCount': instance.retryCount,
      'completedQualities': instance.completedQualities,
      'failedQualities': instance.failedQualities,
    };

HLSPlaylistResponse _$HLSPlaylistResponseFromJson(Map<String, dynamic> json) =>
    HLSPlaylistResponse(
      videoId: json['videoId'] as String,
      isHLSAvailable: json['isHLSAvailable'] as bool,
      transcodingInProgress: json['transcodingInProgress'] as bool?,
      transcodingProgress: (json['transcodingProgress'] as num?)?.toInt(),
      message: json['message'] as String?,
      masterPlaylistUrl: json['masterPlaylistUrl'] as String?,
      fallbackUrl: json['fallbackUrl'] as String?,
      availableQualities: (json['availableQualities'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
    );

Map<String, dynamic> _$HLSPlaylistResponseToJson(
  HLSPlaylistResponse instance,
) => <String, dynamic>{
  'videoId': instance.videoId,
  'isHLSAvailable': instance.isHLSAvailable,
  'transcodingInProgress': instance.transcodingInProgress,
  'transcodingProgress': instance.transcodingProgress,
  'message': instance.message,
  'masterPlaylistUrl': instance.masterPlaylistUrl,
  'fallbackUrl': instance.fallbackUrl,
  'availableQualities': instance.availableQualities,
};
