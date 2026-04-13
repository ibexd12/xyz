class WatchHistoryModel {
  final String id;
  final String userId;
  final String videoId;
  final int watchedDuration; // in seconds
  final int totalDuration; // in seconds
  final double progress; // 0.0 to 1.0
  final DateTime lastWatchedAt;
  final bool completed;

  WatchHistoryModel({
    required this.id,
    required this.userId,
    required this.videoId,
    required this.watchedDuration,
    required this.totalDuration,
    required this.progress,
    required this.lastWatchedAt,
    required this.completed,
  });

  factory WatchHistoryModel.fromJson(Map<String, dynamic> json) {
    return WatchHistoryModel(
      id: json['id'] ?? '',
      userId: json['userId'] ?? '',
      videoId: json['videoId'] ?? '',
      watchedDuration: json['watchedDuration'] ?? 0,
      totalDuration: json['totalDuration'] ?? 0,
      progress: (json['progress'] ?? 0.0).toDouble(),
      lastWatchedAt: json['lastWatchedAt'] != null
          ? DateTime.parse(json['lastWatchedAt'])
          : DateTime.now(),
      completed: json['completed'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'videoId': videoId,
      'watchedDuration': watchedDuration,
      'totalDuration': totalDuration,
      'progress': progress,
      'lastWatchedAt': lastWatchedAt.toIso8601String(),
      'completed': completed,
    };
  }
}
