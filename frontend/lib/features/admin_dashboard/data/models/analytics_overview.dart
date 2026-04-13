/// Analytics Overview Model
class AnalyticsOverview {
  final int totalVideos;
  final int totalViews;
  final int totalLikes;
  final int totalUsers;
  final int activeUsers;
  final int totalRooms;
  final int activeRooms;
  final double averageViewsPerVideo;
  final double averageLikesPerVideo;
  final int totalStorageUsed;
  final List<VideoStats> topVideos;
  final List<AnalyticsUserStats> topUsers;
  final List<DailyStats> dailyStats;

  AnalyticsOverview({
    required this.totalVideos,
    required this.totalViews,
    required this.totalLikes,
    required this.totalUsers,
    required this.activeUsers,
    required this.totalRooms,
    required this.activeRooms,
    required this.averageViewsPerVideo,
    required this.averageLikesPerVideo,
    required this.totalStorageUsed,
    required this.topVideos,
    required this.topUsers,
    required this.dailyStats,
  });

  factory AnalyticsOverview.fromJson(Map<String, dynamic> json) {
    return AnalyticsOverview(
      totalVideos: json['totalVideos'] as int? ?? 0,
      totalViews: json['totalViews'] as int? ?? 0,
      totalLikes: json['totalLikes'] as int? ?? 0,
      totalUsers: json['totalUsers'] as int? ?? 0,
      activeUsers: json['activeUsers'] as int? ?? 0,
      totalRooms: json['totalRooms'] as int? ?? 0,
      activeRooms: json['activeRooms'] as int? ?? 0,
      averageViewsPerVideo: (json['averageViewsPerVideo'] as num?)?.toDouble() ?? 0.0,
      averageLikesPerVideo: (json['averageLikesPerVideo'] as num?)?.toDouble() ?? 0.0,
      totalStorageUsed: json['totalStorageUsed'] as int? ?? 0,
      topVideos: (json['topVideos'] as List<dynamic>?)
              ?.map((v) => VideoStats.fromJson(v as Map<String, dynamic>))
              .toList() ??
          [],
      topUsers: (json['topUsers'] as List<dynamic>?)
              ?.map((u) => AnalyticsUserStats.fromJson(u as Map<String, dynamic>))
              .toList() ??
          [],
      dailyStats: (json['dailyStats'] as List<dynamic>?)
              ?.map((d) => DailyStats.fromJson(d as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalVideos': totalVideos,
      'totalViews': totalViews,
      'totalLikes': totalLikes,
      'totalUsers': totalUsers,
      'activeUsers': activeUsers,
      'totalRooms': totalRooms,
      'activeRooms': activeRooms,
      'averageViewsPerVideo': averageViewsPerVideo,
      'averageLikesPerVideo': averageLikesPerVideo,
      'totalStorageUsed': totalStorageUsed,
      'topVideos': topVideos.map((v) => v.toJson()).toList(),
      'topUsers': topUsers.map((u) => u.toJson()).toList(),
      'dailyStats': dailyStats.map((d) => d.toJson()).toList(),
    };
  }
}

class VideoStats {
  final String id;
  final String title;
  final int views;
  final int likes;
  final DateTime createdAt;
  final String uploaderName;

  VideoStats({
    required this.id,
    required this.title,
    required this.views,
    required this.likes,
    required this.createdAt,
    required this.uploaderName,
  });

  factory VideoStats.fromJson(Map<String, dynamic> json) {
    return VideoStats(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Untitled',
      views: json['views'] as int? ?? 0,
      likes: json['likes'] as int? ?? 0,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
      uploaderName: json['uploaderName'] as String? ?? 'Unknown',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'views': views,
      'likes': likes,
      'createdAt': createdAt.toIso8601String(),
      'uploaderName': uploaderName,
    };
  }
}

class AnalyticsUserStats {
  final String id;
  final String fullName;
  final String email;
  final int videoCount;
  final int totalViews;
  final int totalLikes;
  final DateTime joinedAt;

  AnalyticsUserStats({
    required this.id,
    required this.fullName,
    required this.email,
    required this.videoCount,
    required this.totalViews,
    required this.totalLikes,
    required this.joinedAt,
  });

  factory AnalyticsUserStats.fromJson(Map<String, dynamic> json) {
    return AnalyticsUserStats(
      id: json['id'] as String? ?? '',
      fullName: json['fullName'] as String? ?? 'Unknown',
      email: json['email'] as String? ?? '',
      videoCount: json['videoCount'] as int? ?? 0,
      totalViews: json['totalViews'] as int? ?? 0,
      totalLikes: json['totalLikes'] as int? ?? 0,
      joinedAt: json['joinedAt'] != null
          ? DateTime.parse(json['joinedAt'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'fullName': fullName,
      'email': email,
      'videoCount': videoCount,
      'totalViews': totalViews,
      'totalLikes': totalLikes,
      'joinedAt': joinedAt.toIso8601String(),
    };
  }
}

class DailyStats {
  final DateTime date;
  final int videoUploads;
  final int newUsers;
  final int totalViews;
  final int activeRooms;

  DailyStats({
    required this.date,
    required this.videoUploads,
    required this.newUsers,
    required this.totalViews,
    required this.activeRooms,
  });

  factory DailyStats.fromJson(Map<String, dynamic> json) {
    return DailyStats(
      date: json['date'] != null
          ? DateTime.parse(json['date'] as String)
          : DateTime.now(),
      videoUploads: json['videoUploads'] as int? ?? 0,
      newUsers: json['newUsers'] as int? ?? 0,
      totalViews: json['totalViews'] as int? ?? 0,
      activeRooms: json['activeRooms'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date.toIso8601String(),
      'videoUploads': videoUploads,
      'newUsers': newUsers,
      'totalViews': totalViews,
      'activeRooms': activeRooms,
    };
  }
}
