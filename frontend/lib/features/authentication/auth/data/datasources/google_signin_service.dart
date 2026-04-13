import 'package:google_sign_in/google_sign_in.dart';
import '../../../../../core/auth/env.dart';

class GoogleSigninService {
  final GoogleSignIn _g = GoogleSignIn(
    // For Android, pass the WEB client ID to get an ID Token
    serverClientId: Env.googleWebClientId,
    scopes: <String>['email', 'profile'],
  );

  Future<String?> signInAndGetIdToken() async {
    final account = await _g.signIn();
    if (account == null) return null;
    final auth = await account.authentication;
    return auth.idToken; // send this to backend
  }

  Future<void> signOut() => _g.signOut();
}
