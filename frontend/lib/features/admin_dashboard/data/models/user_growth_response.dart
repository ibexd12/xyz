/// User Growth Data Point
class UserGrowthDataPoint {
  final DateTime date;
  final int newUsers;
  final int totalUsers;
  final int activeUsers;

  UserGrowthDataPoint({
    required this.date,
    required this.newUsers,
    required this.totalUsers,
    required this.activeUsers,
  });

  factory UserGrowthDataPoint.fromJson(Map<String, dynamic> json) {
    return UserGrowthDataPoint(
      date: DateTime.parse(json['date'] as String),
      newUsers: json['newUsers'] as int,
      totalUsers: json['totalUsers'] as int,
      activeUsers: json['activeUsers'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date.toIso8601String(),
      'newUsers': newUsers,
      'totalUsers': totalUsers,
      'activeUsers': activeUsers,
    };
  }
}

/// User Growth Response
class UserGrowthResponse {
  final List<UserGrowthDataPoint> data;
  final int totalNewUsers;
  final int totalActiveUsers;
  final double growthRate;

  UserGrowthResponse({
    required this.data,
    required this.totalNewUsers,
    required this.totalActiveUsers,
    required this.growthRate,
  });

  factory UserGrowthResponse.fromJson(Map<String, dynamic> json) {
    return UserGrowthResponse(
      data: (json['data'] as List<dynamic>)
          .map(
            (item) =>
                UserGrowthDataPoint.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      totalNewUsers: json['totalNewUsers'] as int,
      totalActiveUsers: json['totalActiveUsers'] as int,
      growthRate: (json['growthRate'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'data': data.map((item) => item.toJson()).toList(),
      'totalNewUsers': totalNewUsers,
      'totalActiveUsers': totalActiveUsers,
      'growthRate': growthRate,
    };
  }
}
