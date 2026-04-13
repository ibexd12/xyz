import '../entities/user.dart';
import '../repositories/auth_repository.dart';

class SignUpGoogleUseCase {
  final AuthRepository repo;
  SignUpGoogleUseCase(this.repo);

  Future<(UserEntity, String, String)> call(String idToken) =>
      repo.signUpGoogle(idToken: idToken);
}
