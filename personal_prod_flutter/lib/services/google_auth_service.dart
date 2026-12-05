import 'package:google_sign_in/google_sign_in.dart';

import 'package:personal_prod/api/api_exception.dart';
import 'package:personal_prod/main.dart' show googleServerClientId;

/// Wraps native Google Sign-In to obtain an ID token verified by the Go backend.
class GoogleAuthService {
  GoogleAuthService({String? serverClientId})
      : _serverClientId = _nonEmpty(serverClientId ?? googleServerClientId),
        _googleSignIn = GoogleSignIn(
          scopes: const ['email', 'profile'],
          serverClientId: _nonEmpty(serverClientId ?? googleServerClientId),
        );

  final String? _serverClientId;
  final GoogleSignIn _googleSignIn;

  /// Launches the native Google account picker and returns the signed ID token,
  /// or `null` if the user dismissed the sheet.
  Future<String?> requestIdToken() async {
    if (_serverClientId == null) {
      throw ApiException(
        message:
            'Google Sign-In is missing GOOGLE_SERVER_CLIENT_ID. Run Flutter with '
            '--dart-define=GOOGLE_SERVER_CLIENT_ID=<your-web-client-id>.',
      );
    }
    final account = await _googleSignIn.signIn();
    if (account == null) return null;
    final auth = await account.authentication;
    final token = auth.idToken;
    if (token == null || token.isEmpty) {
      throw ApiException(
        message:
            'Google did not return an ID token. Verify GOOGLE_SERVER_CLIENT_ID is '
            'your Web OAuth Client ID (not the Android one).',
      );
    }
    return token;
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {
      // Best-effort cleanup so the next sign-in shows the account chooser.
    }
  }

  static String? _nonEmpty(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
