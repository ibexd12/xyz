import 'package:flutter/foundation.dart';
import '../datasources/hls_api_service.dart';
import '../models/hls_video_info.dart';
import 'bandwidth_monitor.dart';

/// Service to integrate HLS functionality with existing video player
class HLSIntegrationService {
  final HLSApiService _apiService;
  final BandwidthMonitor _bandwidthMonitor;

  HLSVideoInfo? _currentVideoInfo;
  String? _selectedQuality; // null = auto
  bool _isAdaptiveMode = true;

  HLSIntegrationService({
    required String baseUrl,
  })  : _apiService = HLSApiService(baseUrl: baseUrl),
        _bandwidthMonitor = BandwidthMonitor();

  HLSVideoInfo? get currentVideoInfo => _currentVideoInfo;
  String? get selectedQuality => _selectedQuality;
  bool get isAdaptiveMode => _isAdaptiveMode;
  double? get currentBandwidth => _bandwidthMonitor.currentBandwidthKbps;
  String? get recommendedQuality => _bandwidthMonitor.recommendedQuality;

  /// Initialize HLS for a video
  /// Returns the video URL to use (HLS or fallback)
  Future<VideoPlaybackInfo> initializeVideo(String videoId) async {
    try {
      // Get playlist information
      final playlist = await _apiService.getMasterPlaylist(videoId);

      if (playlist.shouldUseHLS) {
        // HLS is available
        _currentVideoInfo = await _apiService.getTranscodingStatus(videoId);

        return VideoPlaybackInfo(
          videoUrl: playlist.masterPlaylistUrl!,
          isHLS: true,
          availableQualities:
              _currentVideoInfo?.availableQualities.map((q) => q.resolution).toList() ??
                  [],
          transcodingStatus: null,
        );
      } else if (playlist.transcodingInProgress == true) {
        // Transcoding in progress, use fallback
        return VideoPlaybackInfo(
          videoUrl: playlist.fallbackUrl!,
          isHLS: false,
          availableQualities: [],
          transcodingStatus: TranscodingStatusInfo(
            isInProgress: true,
            progress: playlist.transcodingProgress ?? 0,
            message: playlist.message ?? 'Transcoding in progress...',
          ),
        );
      } else {
        // HLS not available, use fallback
        return VideoPlaybackInfo(
          videoUrl: playlist.fallbackUrl!,
          isHLS: false,
          availableQualities: [],
          transcodingStatus: null,
        );
      }
    } catch (e) {
      debugPrint('Error initializing HLS: $e');
      rethrow;
    }
  }

  /// Get transcoding status for a video
  Future<HLSVideoInfo> getTranscodingStatus(String videoId) async {
    _currentVideoInfo = await _apiService.getTranscodingStatus(videoId);
    return _currentVideoInfo!;
  }

  /// Get available quality options
  List<QualityOption> getAvailableQualities() {
    return _currentVideoInfo?.availableQualities ?? [];
  }

  /// Select a specific quality (disables adaptive mode)
  void selectQuality(String quality) {
    _selectedQuality = quality;
    _isAdaptiveMode = false;
    debugPrint('Manual quality selected: $quality');
  }

  /// Enable adaptive quality mode
  void enableAdaptiveMode() {
    _selectedQuality = null;
    _isAdaptiveMode = true;
    debugPrint('Adaptive quality mode enabled');
  }

  /// Record bandwidth sample for adaptive quality
  void recordBandwidthSample({
    required int bytes,
    required Duration duration,
  }) {
    _bandwidthMonitor.recordDownload(bytes: bytes, duration: duration);
  }

  /// Get recommended quality based on current bandwidth
  String? getRecommendedQuality() {
    if (!_isAdaptiveMode) {
      return _selectedQuality;
    }

    final recommended = _bandwidthMonitor.recommendedQuality;
    if (recommended == null) {
      // No bandwidth data yet, start with lowest quality
      final qualities = getAvailableQualities();
      if (qualities.isEmpty) return null;

      // Sort by priority (lowest first)
      qualities.sort((a, b) => a.priority.compareTo(b.priority));
      return qualities.first.resolution;
    }

    // Ensure recommended quality is available
    final available = getAvailableQualities();
    final hasQuality =
        available.any((q) => q.resolution == recommended);

    if (hasQuality) {
      return recommended;
    }

    // Fallback to closest available quality
    return _getClosestAvailableQuality(recommended);
  }

  /// Get closest available quality to target
  String? _getClosestAvailableQuality(String targetQuality) {
    final qualities = getAvailableQualities();
    if (qualities.isEmpty) return null;

    final targetPriority = _getQualityPriority(targetQuality);

    // Find closest quality
    QualityOption? closest;
    int minDiff = 999;

    for (var quality in qualities) {
      final diff = (quality.priority - targetPriority).abs();
      if (diff < minDiff) {
        minDiff = diff;
        closest = quality;
      }
    }

    return closest?.resolution;
  }

  int _getQualityPriority(String quality) {
    switch (quality) {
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

  /// Check if quality should be switched based on bandwidth
  bool shouldSwitchQuality(String currentQuality) {
    if (!_isAdaptiveMode) return false;

    final recommended = getRecommendedQuality();
    if (recommended == null) return false;

    return recommended != currentQuality;
  }

  /// Get quality URL for specific resolution
  String? getQualityUrl(String quality) {
    final qualities = getAvailableQualities();
    final qualityOption = qualities.firstWhere(
      (q) => q.resolution == quality,
      orElse: () => qualities.first,
    );
    return qualityOption.playlistUrl;
  }

  /// Reset bandwidth monitoring
  void resetBandwidth() {
    _bandwidthMonitor.reset();
  }

  /// Dispose resources
  void dispose() {
    _bandwidthMonitor.dispose();
    _apiService.dispose();
  }
}

/// Information about video playback
class VideoPlaybackInfo {
  final String videoUrl;
  final bool isHLS;
  final List<String> availableQualities;
  final TranscodingStatusInfo? transcodingStatus;

  VideoPlaybackInfo({
    required this.videoUrl,
    required this.isHLS,
    required this.availableQualities,
    this.transcodingStatus,
  });

  bool get hasMultipleQualities => availableQualities.length > 1;
  bool get isTranscoding => transcodingStatus?.isInProgress ?? false;
}

/// Transcoding status information
class TranscodingStatusInfo {
  final bool isInProgress;
  final int progress;
  final String message;

  TranscodingStatusInfo({
    required this.isInProgress,
    required this.progress,
    required this.message,
  });
}
