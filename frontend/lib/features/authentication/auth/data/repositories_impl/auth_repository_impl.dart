import 'package:dio/dio.dart';
import '../../../../../core/auth/token_storage.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remote;
  final TokenStorage tokens;

  AuthRepositoryImpl({required this.remote, required this.tokens});

  @override
  Future<(UserEntity, String, String)> signInEmail({
    required String email,
    required String password,
  }) async {
    final r = await remote.loginEmail(email: email, password: password);
    if (!r.success ||
        r.user == null ||
        r.accessToken == null ||
        r.refreshToken == null) {
      throw DioException(requestOptions: RequestOptions(), message: r.message);
    }
    await tokens.saveTokens(r.accessToken!, r.refreshToken!);
    return (r.user!.toEntity(), r.accessToken!, r.refreshToken!);
  }

  @override
  Future<(UserEntity, String, String)> signUpEmail({
    required String fullName,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    final r = await remote.signupEmail(
      fullName: fullName,
      email: email,
      password: password,
      confirmPassword: confirmPassword,
    );
    if (!r.success ||
        r.user == null ||
        r.accessToken == null ||
        r.refreshToken == null) {
      throw DioException(requestOptions: RequestOptions(), message: r.message);
    }
    await tokens.saveTokens(r.accessToken!, r.refreshToken!);
    return (r.user!.toEntity(), r.accessToken!, r.refreshToken!);
  }

  @override
  Future<(UserEntity, String, String)> signInGoogle({
    required String idToken,
  }) async {
    final r = await remote.googleLogin(idToken: idToken);
    if (!r.success ||
        r.user == null ||
        r.accessToken == null ||
        r.refreshToken == null) {
      throw DioException(requestOptions: RequestOptions(), message: r.message);
    }
    await tokens.saveTokens(r.accessToken!, r.refreshToken!);
    return (r.user!.toEntity(), r.accessToken!, r.refreshToken!);
  }

  @override
  Future<(UserEntity, String, String)> signUpGoogle({
    required String idToken,
  }) async {
    final r = await remote.googleSignup(idToken: idToken);
    if (!r.success ||
        r.user == null ||
        r.accessToken == null ||
        r.refreshToken == null) {
      throw DioException(requestOptions: RequestOptions(), message: r.message);
    }
    await tokens.saveTokens(r.accessToken!, r.refreshToken!);
    return (r.user!.toEntity(), r.accessToken!, r.refreshToken!);
  }

  @override
  Future<void> logout() async {
    await tokens.clear();
    await remote.logout();
  }
}
