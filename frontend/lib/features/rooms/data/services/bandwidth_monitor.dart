import 'dart:async';
import 'package:flutter/foundation.dart';

/// Monitors network bandwidth and recommends quality based on download speed
class BandwidthMonitor {
  final List<BandwidthSample> _samples = [];
  final int _maxSamples = 10;
  Timer? _cleanupTimer;

  double? _currentBandwidthKbps;
  String? _recommendedQuality;

  double? get currentBandwidthKbps => _currentBandwidthKbps;
  String? get recommendedQuality => _recommendedQuality;

  BandwidthMonitor() {
    // Clean up old samples every 30 seconds
    _cleanupTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _cleanupOldSamples();
    });
  }

  /// Record a download sample
  void recordDownload({
    required int bytes,
    required Duration duration,
  }) {
    if (duration.inMilliseconds == 0) return;

    final speedKbps = (bytes * 8) / duration.inMilliseconds; // Kbps
    final sample = BandwidthSample(
      speedKbps: speedKbps,
      timestamp: DateTime.now(),
    );

    _samples.add(sample);

    // Keep only recent samples
    if (_samples.length > _maxSamples) {
      _samples.removeAt(0);
    }

    _updateBandwidth();
  }

  /// Calculate average bandwidth from recent samples
  void _updateBandwidth() {
    if (_samples.isEmpty) {
      _currentBandwidthKbps = null;
      _recommendedQuality = null;
      return;
    }

    // Calculate weighted average (recent samples have more weight)
    double totalWeight = 0;
    double weightedSum = 0;

    for (int i = 0; i < _samples.length; i++) {
      final weight = i + 1; // More recent = higher weight
      weightedSum += _samples[i].speedKbps * weight;
      totalWeight += weight;
    }

    _currentBandwidthKbps = weightedSum / totalWeight;
    _recommendedQuality = _getRecommendedQuality(_currentBandwidthKbps!);

    debugPrint(
        'Bandwidth: ${_currentBandwidthKbps!.toStringAsFixed(0)} Kbps -> Recommended: $_recommendedQuality');
  }

  /// Get recommended quality based on bandwidth
  String _getRecommendedQuality(double bandwidthKbps) {
    // Add buffer (use 70% of available bandwidth for safety)
    final usableBandwidth = bandwidthKbps * 0.7;

    if (usableBandwidth >= 4500) {
      return '1080p'; // 5000 Kbps bitrate
    } else if (usableBandwidth >= 2000) {
      return '720p'; // 2500 Kbps bitrate
    } else if (usableBandwidth >= 800) {
      return '480p'; // 1000 Kbps bitrate
    } else {
      return '360p'; // 600 Kbps bitrate
    }
  }

  /// Clean up samples older than 2 minutes
  void _cleanupOldSamples() {
    final cutoff = DateTime.now().subtract(const Duration(minutes: 2));
    _samples.removeWhere((sample) => sample.timestamp.isBefore(cutoff));
    _updateBandwidth();
  }

  /// Reset all samples
  void reset() {
    _samples.clear();
    _currentBandwidthKbps = null;
    _recommendedQuality = null;
  }

  void dispose() {
    _cleanupTimer?.cancel();
    _samples.clear();
  }
}

class BandwidthSample {
  final double speedKbps;
  final DateTime timestamp;

  BandwidthSample({
    required this.speedKbps,
    required this.timestamp,
  });
}
