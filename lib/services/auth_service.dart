import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config.dart';
import '../data/models.dart';

/// Thrown when the user closes the Google account picker on purpose.
class SignInCancelled implements Exception {
  const SignInCancelled();
}

/// Google Sign-In is the single sign-on for both the app account (Supabase)
/// and Google Calendar access. Calendar permission is requested right after
/// picking an account so the user only goes through one sign-in flow.
class AuthService {
  AuthService();

  GoogleSignInAccount? _googleAccount;
  bool _googleReady = false;
  bool _calendarGranted = false;

  GoogleSignInAccount? get googleAccount => _googleAccount;
  bool get calendarGranted => _calendarGranted;

  Future<void> initGoogle() async {
    if (!AppConfig.hasGoogle) return;
    try {
      await GoogleSignIn.instance.initialize(
        serverClientId: AppConfig.googleWebClientId,
      );
      _googleReady = true;
    } catch (_) {
      _googleReady = false;
    }
  }

  /// Silently restores the Google account (if one was used on this device).
  Future<void> tryRestoreGoogle() async {
    if (!_googleReady) return;
    try {
      _googleAccount = await GoogleSignIn.instance
          .attemptLightweightAuthentication();
    } catch (_) {
      _googleAccount = null;
    }
  }

  /// Restores the Supabase session and tries a silent Google sign-in so
  /// Calendar sync can keep working after the app was closed.
  Future<AppUser?> restoreSession() async {
    if (!AppConfig.isConfigured) return null;
    await tryRestoreGoogle();
    final current = Supabase.instance.client.auth.currentUser;
    if (current == null) return null;
    return _toAppUser(current, account: _googleAccount);
  }

  Future<AppUser> signInWithGoogle() async {
    if (!_googleReady) {
      await initGoogle();
    }
    if (!_googleReady) {
      throw StateError('Google Sign-In is not initialized.');
    }
    GoogleSignInAccount account;
    try {
      account = await GoogleSignIn.instance.authenticate(
        scopeHint: const [AppConfig.calendarScope],
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const SignInCancelled();
      }
      rethrow;
    }
    _googleAccount = account;
    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw StateError('Google did not return an ID token.');
    }

    // Calendar permission is part of the same flow. If the user declines it,
    // sign-in still succeeds and Calendar can be connected from Settings.
    String? accessToken;
    try {
      final authz = await account.authorizationClient.authorizeScopes(const [
        AppConfig.calendarScope,
      ]);
      accessToken = authz.accessToken;
      _calendarGranted = true;
    } catch (_) {
      _calendarGranted = false;
    }

    final response = await Supabase.instance.client.auth.signInWithIdToken(
      provider: OAuthProvider.google,
      idToken: idToken,
      accessToken: accessToken,
    );
    final user = response.user;
    if (user == null) {
      throw StateError('Supabase did not return a user.');
    }
    return _toAppUser(user, account: account);
  }

  /// Silent access token for the Calendar API.
  Future<String?> calendarAccessToken({bool interactive = false}) async {
    var account = _googleAccount;
    if (account == null && interactive) {
      account = await _pickAccountForCalendar();
    }
    if (account == null) return null;
    try {
      GoogleSignInClientAuthorization? authz = await account.authorizationClient
          .authorizationForScopes(const [AppConfig.calendarScope]);
      if (authz == null && interactive) {
        authz = await account.authorizationClient.authorizeScopes(const [
          AppConfig.calendarScope,
        ]);
      }
      if (authz != null) {
        _calendarGranted = true;
        return authz.accessToken;
      }
      _calendarGranted = false;
      return null;
    } catch (_) {
      _calendarGranted = false;
      return null;
    }
  }

  /// Interactive (re)connect used from Settings and the Reminders banner.
  Future<bool> authorizeCalendar() async {
    if (!_googleReady) return false;
    try {
      var account = _googleAccount;
      account ??= await _pickAccountForCalendar();
      if (account == null) return false;
      final authz = await account.authorizationClient.authorizeScopes(const [
        AppConfig.calendarScope,
      ]);
      _calendarGranted = authz.accessToken.isNotEmpty;
      return _calendarGranted;
    } catch (_) {
      return false;
    }
  }

  Future<GoogleSignInAccount?> _pickAccountForCalendar() async {
    try {
      final account = await GoogleSignIn.instance.authenticate(
        scopeHint: const [AppConfig.calendarScope],
      );
      _googleAccount = account;
      return account;
    } catch (_) {
      return null;
    }
  }

  Future<void> signOut() async {
    try {
      if (AppConfig.hasSupabase) {
        await Supabase.instance.client.auth.signOut();
      }
    } catch (_) {
      // Local sign-out still proceeds.
    }
    try {
      if (_googleReady) {
        await GoogleSignIn.instance.signOut();
      }
    } catch (_) {
      // Ignore.
    }
    _googleAccount = null;
    _calendarGranted = false;
  }

  AppUser _toAppUser(User user, {GoogleSignInAccount? account}) {
    final meta = user.userMetadata ?? const <String, dynamic>{};
    final name =
        account?.displayName ??
        (meta['full_name'] ?? meta['name'])?.toString() ??
        user.email?.split('@').first;
    final photo =
        account?.photoUrl ??
        (meta['avatar_url'] ?? meta['picture'])?.toString();
    return AppUser(
      id: user.id,
      email: user.email ?? account?.email ?? '',
      name: name,
      photoUrl: photo,
    );
  }
}
