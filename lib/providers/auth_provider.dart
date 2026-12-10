import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../core/error_messages.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';

/// Where the user is in the sign-in process. [AuthGate] shows a different
/// screen for each value, so the session logic lives here and not in widgets.
enum SessionStatus {
  /// Firebase has not reported the saved session yet (app just started).
  initializing,
  signedOut,

  /// Signed in to Firebase, but the email address has not been verified yet.
  emailNotVerified,

  /// Signed in to Firebase; waiting for the Firestore profile.
  loadingProfile,
  signedIn,

  /// Signed in, but there is no profile document (or it has no valid role).
  profileProblem,
}

/// Holds the session for the whole app: who is signed in, their profile and
/// role, plus any in-progress auth action. Screens read it with
/// `context.watch<AuthProvider>()` and call its methods instead of calling
/// Firebase directly.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._service) {
    _authSubscription = _service.authStateChanges().listen(
      _onAuthStateChanged,
      onError: (Object error) {
        _problem = friendlyError(error);
        _status = SessionStatus.signedOut;
        notifyListeners();
      },
    );
  }

  final AuthService _service;
  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<AppUser?>? _profileSubscription;

  SessionStatus _status = SessionStatus.initializing;
  AppUser? _user;
  String? _problem;
  bool _busy = false;
  bool _registering = false;

  SessionStatus get status => _status;
  AppUser? get user => _user;
  bool get isBusy => _busy;

  /// The signed-in but unverified email, shown on the verification screen.
  String? get pendingEmail => _service.currentUser?.email;

  /// Explanation shown on the profile-problem screen.
  String? get problem => _problem;

  // ------------------------------------------------------------- session

  void _onAuthStateChanged(User? firebaseUser) {
    _profileSubscription?.cancel();
    _profileSubscription = null;

    if (firebaseUser == null) {
      _user = null;
      _status = SessionStatus.signedOut;
      notifyListeners();
      return;
    }

    // Password-based accounts only: email must be verified before the app
    // trusts it belongs to the person who owns that ALU address.
    if (!firebaseUser.emailVerified) {
      _user = null;
      _status = SessionStatus.emailNotVerified;
      notifyListeners();
      return;
    }

    _status = SessionStatus.loadingProfile;
    _problem = null;
    notifyListeners();
    _listenToProfile(firebaseUser.uid);
  }

  /// Called by the "I've verified, continue" button: Firebase does not push
  /// an update when the email is confirmed, so the app must reload and
  /// re-check explicitly.
  Future<void> refreshEmailVerification() async {
    _busy = true;
    notifyListeners();
    try {
      final user = await _service.reloadUser();
      _onAuthStateChanged(user);
      if (_status == SessionStatus.emailNotVerified) {
        _problem = 'Still not verified. Open the link in the email, then try again.';
      }
    } catch (error) {
      _problem = friendlyError(error);
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<String?> resendVerificationEmail() {
    return _run(() => _service.sendEmailVerification());
  }

  void _listenToProfile(String uid) {
    _profileSubscription = _service.watchProfile(uid).listen(
      (profile) {
        if (profile == null) {
          // During registration the auth account exists a moment before the
          // profile document is written. Keep showing the loader instead of
          // flashing an error; the stream fires again once it is saved.
          if (_registering) return;
          _user = null;
          _status = SessionStatus.profileProblem;
          _problem = 'No profile was found for this account. '
              'If you were just registered by staff, ask them to finish setting up your account.';
        } else if (profile.role == UserRole.unknown) {
          _user = null;
          _status = SessionStatus.profileProblem;
          _problem = 'Your account does not have a valid role yet. '
              'Please contact campus administration.';
        } else {
          _user = profile;
          _status = SessionStatus.signedIn;
          _problem = null;
        }
        notifyListeners();
      },
      onError: (Object error) {
        _user = null;
        _status = SessionStatus.profileProblem;
        _problem = 'Could not load your profile. ${friendlyError(error)}';
        notifyListeners();
      },
    );
  }

  /// Used by the "Try again" button on the profile-problem screen.
  void retryProfile() {
    final uid = _service.currentUser?.uid;
    if (uid == null) return;
    _profileSubscription?.cancel();
    _status = SessionStatus.loadingProfile;
    notifyListeners();
    _listenToProfile(uid);
  }

  // ------------------------------------------------------------- actions
  // Each action returns null on success or a friendly error message.

  Future<String?> login(String email, String password) {
    return _run(() => _service.login(email: email, password: password));
  }

  Future<String?> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _registering = true;
    try {
      return await _run(
        () => _service.registerStudent(
          fullName: fullName,
          email: email,
          password: password,
        ),
      );
    } finally {
      _registering = false;
      // If the profile arrived while we were registering, nothing to do.
      // If registration failed, the account was rolled back and signed out.
    }
  }

  Future<String?> sendPasswordReset(String email) {
    return _run(() => _service.sendPasswordReset(email));
  }

  Future<void> logout() async {
    await _profileSubscription?.cancel();
    _profileSubscription = null;
    await _service.logout();
  }

  Future<String?> _run(Future<void> Function() action) async {
    if (_busy) return 'Please wait, still working on your last request.';
    _busy = true;
    notifyListeners();
    try {
      await action();
      return null;
    } catch (error) {
      return friendlyError(error);
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _profileSubscription?.cancel();
    super.dispose();
  }
}
