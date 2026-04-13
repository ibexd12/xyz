import '../../../../core/auth/env.dart';

class ContinueWatchingModel {
  final String id;
  final String title;
  final String subtitle; // Time remaining
  final double progress; // 0.0 to 1.0
  final String thumbnailUrl;
  final String videoUrl;
  final int duration; // Total duration in seconds
  final int watchedDuration; // Watched duration in seconds
  final DateTime lastWatchedAt;

  ContinueWatchingModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.progress,
    required this.thumbnailUrl,
    required this.videoUrl,
    required this.duration,
    required this.watchedDuration,
    required this.lastWatchedAt,
  });

  factory ContinueWatchingModel.fromJson(Map<String, dynamic> json) {
    String rawVideoUrl = (json['videoUrl'] ?? json['url'] ?? '').toString().trim();
    String fullVideoUrl = rawVideoUrl;

    if (rawVideoUrl.isNotEmpty && !rawVideoUrl.startsWith('http')) {
      final path = rawVideoUrl.startsWith('/') ? rawVideoUrl : '/$rawVideoUrl';
      fullVideoUrl = '${Env.baseUrl}$path';
    } else if (rawVideoUrl.startsWith('http')) {
      try {
        final uri = Uri.parse(rawVideoUrl);
        final host = uri.host.toLowerCase();
        final needsLoopbackRewrite =
            host == 'localhost' ||
            host == '127.0.0.1' ||
            host == '0.0.0.0' ||
            host == '::1';

        // Keep backend-provided LAN URLs as-is; only normalize loopback hosts.
        if (needsLoopbackRewrite) {
          final pathAndQuery =
              uri.path + (uri.hasQuery ? '?${uri.query}' : '');
          fullVideoUrl = '${Env.baseUrl}$pathAndQuery';
        }
      } catch (_) {
        // Keep original URL if parsing fails.
      }
    }

    return ContinueWatchingModel(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      subtitle: json['subtitle'] ?? '',
      progress: (json['progress'] ?? 0.0).toDouble(),
      thumbnailUrl: json['thumbnailUrl'] ?? '',
      videoUrl: fullVideoUrl,
      duration: json['duration'] ?? 0,
      watchedDuration: json['watchedDuration'] ?? 0,
      lastWatchedAt: DateTime.parse(json['lastWatchedAt'] ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'subtitle': subtitle,
      'progress': progress,
      'thumbnailUrl': thumbnailUrl,
      'videoUrl': videoUrl,
      'duration': duration,
      'watchedDuration': watchedDuration,
      'lastWatchedAt': lastWatchedAt.toIso8601String(),
    };
  }
}
