import '../entities/user.dart';

abstract class AuthRepository {
  Future<(UserEntity user, String access, String refresh)> signInEmail({
    required String email,
    required String password,
  });

  Future<(UserEntity user, String access, String refresh)> signUpEmail({
    required String fullName,
    required String email,
    required String password,
    required String confirmPassword,
  });

  Future<(UserEntity user, String access, String refresh)> signInGoogle({
    required String idToken,
  });

  Future<(UserEntity user, String access, String refresh)> signUpGoogle({
    required String idToken,
  });

  Future<void> logout();
}
