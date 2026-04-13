import '../../domain/entities/user.dart';

class UserModel {
  final String id;
  final String email;
  final String fullName;
  final int role;
  final bool isEmailVerified;
  final DateTime createdAt;
  final String? profilePictureUrl;

  UserModel({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    required this.isEmailVerified,
    required this.createdAt,
    this.profilePictureUrl,
  });

  factory UserModel.fromJson(Map<String, dynamic> j) => UserModel(
    id: j['id'] ?? j['_id'] ?? '',
    email: j['email'] ?? '',
    fullName: j['fullName'] ?? '',
    role: j['role'] is int ? j['role'] : int.tryParse('${j['role']}') ?? 1,
    isEmailVerified: j['isEmailVerified'] ?? false,
    createdAt: DateTime.tryParse(j['createdAt'] ?? '') ?? DateTime.now(),
    profilePictureUrl: j['profilePictureUrl'],
  );

  UserEntity toEntity() => UserEntity(
    id: id,
    email: email,
    fullName: fullName,
    role: role,
    isEmailVerified: isEmailVerified,
    createdAt: createdAt,
    profilePictureUrl: profilePictureUrl,
  );
}
