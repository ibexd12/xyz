import 'user_model.dart';

class AuthResponseModel {
  final bool success;
  final String message;
  final String? accessToken;
  final String? refreshToken;
  final UserModel? user;

  AuthResponseModel({
    required this.success,
    required this.message,
    this.accessToken,
    this.refreshToken,
    this.user,
  });

  factory AuthResponseModel.fromJson(Map<String, dynamic> j) =>
      AuthResponseModel(
        success: j['success'] ?? false,
        message: j['message'] ?? '',
        accessToken: j['accessToken'],
        refreshToken: j['refreshToken'],
        user: j['user'] != null ? UserModel.fromJson(j['user']) : null,
      );
}
