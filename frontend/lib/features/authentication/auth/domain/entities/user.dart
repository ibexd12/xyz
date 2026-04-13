class UserEntity {
  final String id;
  final String email;
  final String fullName;
  final int role;
  final bool isEmailVerified;
  final DateTime createdAt;
  final String? profilePictureUrl;

  const UserEntity({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    required this.isEmailVerified,
    required this.createdAt,
    this.profilePictureUrl,
  });
}
