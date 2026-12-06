import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../firebase_options.dart';
import '../models/user_profile.dart';

enum AuthResultStatus { success, cancelled, unavailable, error }

class AuthenticatedUser {
  const AuthenticatedUser({
    required this.id,
    this.provider = AuthProvider.google,
    this.displayName,
    this.email,
    this.photoUrl,
  });

  final String id;
  final AuthProvider provider;
  final String? displayName;
  final String? email;
  final String? photoUrl;
}

class AuthResult {
  const AuthResult._(this.status, {this.user, this.message});

  const AuthResult.success(AuthenticatedUser user)
    : this._(AuthResultStatus.success, user: user);

  const AuthResult.cancelled() : this._(AuthResultStatus.cancelled);

  const AuthResult.unavailable(String message)
    : this._(AuthResultStatus.unavailable, message: message);

  const AuthResult.error(String message)
    : this._(AuthResultStatus.error, message: message);

  final AuthResultStatus status;
  final AuthenticatedUser? user;
  final String? message;
}

abstract class BrickAuthService {
  Future<AuthResult> signInWithGoogle();
  Future<AuthResult> signInWithApple();
  Future<void> signOut();
  Future<AuthenticatedUser?> currentUser();
}

class FirebaseBrickAuthService implements BrickAuthService {
  FirebaseBrickAuthService();

  bool _initialized = false;
  bool _googleSignInInitialized = false;

  @override
  Future<AuthenticatedUser?> currentUser() async {
    if (!await _initializeIfConfigured()) return null;
    final user = FirebaseAuth.instance.currentUser;
    return user == null ? null : _fromFirebaseUser(user);
  }

  @override
  Future<AuthResult> signInWithGoogle() async {
    if (!await _initializeIfConfigured()) {
      return const AuthResult.unavailable(
        'Firebase is not configured yet. Add the Firebase project files first.',
      );
    }

    try {
      final credential = kIsWeb
          ? await FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider())
          : await _signInWithGoogleNative();
      final user = credential.user;
      if (user == null) return const AuthResult.cancelled();
      return AuthResult.success(
        _fromFirebaseUser(user, provider: AuthProvider.google),
      );
    } on FirebaseAuthException catch (error) {
      return AuthResult.error(error.message ?? error.code);
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        return const AuthResult.cancelled();
      }
      return AuthResult.error(error.description ?? error.code.name);
    } catch (error) {
      return AuthResult.error(error.toString());
    }
  }

  @override
  Future<AuthResult> signInWithApple() async {
    if (!await _initializeIfConfigured()) {
      return const AuthResult.unavailable(
        'Firebase is not configured yet. Add the Firebase project files first.',
      );
    }

    try {
      final provider = AppleAuthProvider()
        ..addScope('email')
        ..addScope('name');
      final credential = kIsWeb
          ? await FirebaseAuth.instance.signInWithPopup(provider)
          : await FirebaseAuth.instance.signInWithProvider(provider);
      final user = credential.user;
      if (user == null) return const AuthResult.cancelled();
      return AuthResult.success(
        _fromFirebaseUser(user, provider: AuthProvider.apple),
      );
    } on FirebaseAuthException catch (error) {
      if (_isCancelledAuthCode(error.code)) {
        return const AuthResult.cancelled();
      }
      return AuthResult.error(error.message ?? error.code);
    } catch (error) {
      return AuthResult.error(error.toString());
    }
  }

  @override
  Future<void> signOut() async {
    if (!await _initializeIfConfigured()) return;
    await FirebaseAuth.instance.signOut();
    if (!kIsWeb) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        // The platform sign-out can fail when Google Sign-In was never opened.
      }
    }
  }

  Future<UserCredential> _signInWithGoogleNative() async {
    await _initializeGoogleSignIn();
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Best effort: clearing the cached Google account keeps account switching
      // from silently reusing the previous choice.
    }
    final googleUser = await GoogleSignIn.instance.authenticate();
    final googleAuth = googleUser.authentication;
    final idToken = googleAuth.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw FirebaseAuthException(
        code: 'missing-google-id-token',
        message:
            'Google did not return the sign-in token Firebase needs. Check the Firebase Google provider and OAuth client IDs.',
      );
    }
    final credential = GoogleAuthProvider.credential(idToken: idToken);
    return FirebaseAuth.instance.signInWithCredential(credential);
  }

  Future<void> _initializeGoogleSignIn() async {
    if (_googleSignInInitialized) return;
    await GoogleSignIn.instance.initialize(
      clientId: _nativeGoogleClientId,
      serverClientId: DefaultFirebaseOptions.googleWebClientId,
    );
    _googleSignInInitialized = true;
  }

  String? get _nativeGoogleClientId {
    if (kIsWeb) return null;
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS ||
      TargetPlatform.macOS => DefaultFirebaseOptions.googleAppleClientId,
      _ => null,
    };
  }

  Future<bool> _initializeIfConfigured() async {
    if (_initialized) return true;
    final options = DefaultFirebaseOptions.currentPlatform;
    if (!_optionsLookConfigured(options)) return false;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: options);
      }
      _initialized = true;
      return true;
    } catch (_) {
      return false;
    }
  }

  bool _optionsLookConfigured(FirebaseOptions options) {
    return options.apiKey.isNotEmpty &&
        options.appId.isNotEmpty &&
        options.messagingSenderId.isNotEmpty &&
        options.projectId.isNotEmpty &&
        options.projectId != 'brick-placeholder';
  }

  bool _isCancelledAuthCode(String code) {
    return code == 'canceled' ||
        code == 'cancelled' ||
        code == 'user-cancelled' ||
        code == 'web-context-cancelled' ||
        code == 'popup-closed-by-user';
  }

  AuthenticatedUser _fromFirebaseUser(User user, {AuthProvider? provider}) {
    return AuthenticatedUser(
      id: user.uid,
      provider: provider ?? _providerForFirebaseUser(user),
      displayName: user.displayName,
      email: user.email,
      photoUrl: user.photoURL,
    );
  }

  AuthProvider _providerForFirebaseUser(User user) {
    final providerIds = {
      for (final provider in user.providerData) provider.providerId,
    };
    if (providerIds.contains('apple.com')) return AuthProvider.apple;
    if (providerIds.contains('google.com')) return AuthProvider.google;
    return AuthProvider.google;
  }
}
