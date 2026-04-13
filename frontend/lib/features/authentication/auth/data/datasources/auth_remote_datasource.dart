// ignore: unused_import
import "package:dio/dio.dart";
import '../../../../../../core/auth/api_client.dart';
import '../models/auth_response_model.dart';

class AuthRemoteDataSource {
  final ApiClient client;
  AuthRemoteDataSource(this.client);

  Future<AuthResponseModel> signupEmail({
    required String fullName,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    final res = await client.dio.post(
      '/auth/register',
      data: {
        'fullName': fullName,
        'email': email,
        'password': password,
        'confirmPassword': confirmPassword,
      },
    );
    return AuthResponseModel.fromJson(res.data);
  }

  Future<AuthResponseModel> loginEmail({
    required String email,
    required String password,
  }) async {
    final res = await client.dio.post(
      '/auth/login',
      data: {'email': email, 'password': password},
    );
    return AuthResponseModel.fromJson(res.data);
  }

  Future<AuthResponseModel> googleSignup({required String idToken}) async {
    final res = await client.dio.post(
      '/auth/google-signup',
      data: {'idToken': idToken},
    );
    return AuthResponseModel.fromJson(res.data);
  }

  Future<AuthResponseModel> googleLogin({required String idToken}) async {
    final res = await client.dio.post(
      '/auth/google-login',
      data: {'idToken': idToken},
    );
    return AuthResponseModel.fromJson(res.data);
  }

  Future<void> logout() async {
    await client.dio.post('/auth/logout');
  }
}
