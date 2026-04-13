/// Content Statistics Model
class ContentStats {
  final int totalContent;
  final int pendingContent;
  final int approvedContent;
  final int rejectedContent;
  final int totalViews;
  final int totalLikes;
  final double averageViewsPerContent;
  final double averageLikesPerContent;

  ContentStats({
    required this.totalContent,
    required this.pendingContent,
    required this.approvedContent,
    required this.rejectedContent,
    required this.totalViews,
    required this.totalLikes,
    required this.averageViewsPerContent,
    required this.averageLikesPerContent,
  });

  factory ContentStats.fromJson(Map<String, dynamic> json) {
    return ContentStats(
      totalContent: json['totalContent'] as int,
      pendingContent: json['pendingContent'] as int,
      approvedContent: json['approvedContent'] as int,
      rejectedContent: json['rejectedContent'] as int,
      totalViews: json['totalViews'] as int,
      totalLikes: json['totalLikes'] as int,
      averageViewsPerContent: (json['averageViewsPerContent'] as num)
          .toDouble(),
      averageLikesPerContent: (json['averageLikesPerContent'] as num)
          .toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalContent': totalContent,
      'pendingContent': pendingContent,
      'approvedContent': approvedContent,
      'rejectedContent': rejectedContent,
      'totalViews': totalViews,
      'totalLikes': totalLikes,
      'averageViewsPerContent': averageViewsPerContent,
      'averageLikesPerContent': averageLikesPerContent,
    };
  }
}
