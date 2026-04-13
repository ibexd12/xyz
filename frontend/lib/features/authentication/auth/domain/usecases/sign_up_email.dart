import '../entities/user.dart';
import '../repositories/auth_repository.dart';

class SignUpEmailUseCase {
  final AuthRepository repo;
  SignUpEmailUseCase(this.repo);

  Future<(UserEntity, String, String)> call({
    required String fullName,
    required String email,
    required String password,
    required String confirmPassword,
  }) => repo.signUpEmail(
    fullName: fullName,
    email: email,
    password: password,
    confirmPassword: confirmPassword,
  );
}
