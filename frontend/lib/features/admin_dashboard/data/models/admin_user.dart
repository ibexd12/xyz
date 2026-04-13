/// Admin User Model
class AdminUser {
  final String id;
  final String email;
  final String fullName;
  final int role; // 1 = User, 2 = Admin
  final bool isEmailVerified;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? lastLoginAt;
  final String? ipAddress;
  final String? deviceName;
  final String? userAgent;
  final String? profilePictureUrl;
  final String? googleId;

  AdminUser({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    required this.isEmailVerified,
    required this.isActive,
    required this.createdAt,
    this.lastLoginAt,
    this.ipAddress,
    this.deviceName,
    this.userAgent,
    this.profilePictureUrl,
    this.googleId,
  });

  factory AdminUser.fromJson(Map<String, dynamic> json) {
    // Handle MongoDB ObjectId which comes as an object
    String getId(dynamic idField) {
      if (idField is String) return idField;
      if (idField is Map) return idField['\$oid'] ?? idField['timestamp']?.toString() ?? '';
      return idField.toString();
    }

    // Handle role which might be string or int
    int getRole(dynamic roleField) {
      if (roleField is int) return roleField;
      if (roleField is String) {
        return roleField.toLowerCase() == 'admin' ? 2 : 1;
      }
      return 1;
    }

    // Handle fullName which might be in userName or fullName field
    String getFullName(Map<String, dynamic> json) {
      if (json['fullName'] != null && (json['fullName'] as String).isNotEmpty) {
        return json['fullName'] as String;
      }
      if (json['userName'] != null && (json['userName'] as String).isNotEmpty) {
        return json['userName'] as String;
      }
      return json['email'] as String? ?? 'Unknown User';
    }

    return AdminUser(
      id: getId(json['id']),
      email: json['email'] as String,
      fullName: getFullName(json),
      role: getRole(json['role']),
      isEmailVerified: json['isEmailVerified'] as bool? ?? false,
      isActive: json['isActive'] as bool? ?? true,
      createdAt: DateTime.parse(json['createdAt'] as String),
      lastLoginAt: json['lastLoginAt'] != null
          ? DateTime.parse(json['lastLoginAt'] as String)
          : json['lastLogin'] != null
              ? DateTime.parse(json['lastLogin'] as String)
              : null,
      ipAddress: json['ipAddress'] as String?,
      deviceName: json['deviceName'] as String?,
      userAgent: json['userAgent'] as String?,
      profilePictureUrl: json['profilePictureUrl'] as String? ?? json['avatarUrl'] as String?,
      googleId: json['googleId'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'fullName': fullName,
      'role': role,
      'isEmailVerified': isEmailVerified,
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
      'lastLoginAt': lastLoginAt?.toIso8601String(),
      'ipAddress': ipAddress,
      'deviceName': deviceName,
      'userAgent': userAgent,
      'profilePictureUrl': profilePictureUrl,
      'googleId': googleId,
    };
  }

  String get roleString => role == 2 ? 'Admin' : 'User';
  String get statusString => isActive ? 'Active' : 'Banned';
}
