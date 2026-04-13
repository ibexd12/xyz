import '../entities/user.dart';
import '../repositories/auth_repository.dart';

class SignInEmailUseCase {
  final AuthRepository repo;
  SignInEmailUseCase(this.repo);

  Future<(UserEntity, String, String)> call({
    required String email,
    required String password,
  }) => repo.signInEmail(email: email, password: password);
}
