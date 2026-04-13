/// User Statistics Model
class UserStats {
  final int totalUsers;
  final int activeUsers;
  final int verifiedUsers;
  final int adminUsers;
  final int activeLastWeek;

  UserStats({
    required this.totalUsers,
    required this.activeUsers,
    required this.verifiedUsers,
    required this.adminUsers,
    required this.activeLastWeek,
  });

  factory UserStats.fromJson(Map<String, dynamic> json) {
    return UserStats(
      totalUsers: json['totalUsers'] as int,
      activeUsers: json['activeUsers'] as int,
      verifiedUsers: json['verifiedUsers'] as int,
      adminUsers: json['adminUsers'] as int,
      activeLastWeek: json['activeLastWeek'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalUsers': totalUsers,
      'activeUsers': activeUsers,
      'verifiedUsers': verifiedUsers,
      'adminUsers': adminUsers,
      'activeLastWeek': activeLastWeek,
    };
  }
}
