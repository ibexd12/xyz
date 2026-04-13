import '../entities/user.dart';
import '../repositories/auth_repository.dart';

class SignInGoogleUseCase {
  final AuthRepository repo;
  SignInGoogleUseCase(this.repo);

  Future<(UserEntity, String, String)> call(String idToken) =>
      repo.signInGoogle(idToken: idToken);
}
