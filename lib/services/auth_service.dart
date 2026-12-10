import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/app_exception.dart';
import '../core/validators.dart';
import '../models/app_user.dart';

/// Talks to Firebase Authentication and the `users` collection.
///
/// This class has no UI code and holds no state of its own; the
/// [AuthProvider] uses it and exposes the session to the widgets.
class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  static const Duration _timeout = Duration(seconds: 20);

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  /// Live profile: emits again whenever the `users/{uid}` document changes,
  /// so a role change made by an administrator is picked up immediately.
  Stream<AppUser?> watchProfile(String uid) {
    return _db.collection('users').doc(uid).snapshots().map((snapshot) {
      final data = snapshot.data();
      return data == null ? null : AppUser.fromMap(uid, data);
    });
  }

  Future<void> login({required String email, required String password}) async {
    await _auth
        .signInWithEmailAndPassword(email: email.trim(), password: password)
        .timeout(_timeout);
  }

  /// Creates the Firebase Auth account AND the Firestore profile. Students can
  /// only ever register with the `student` role; staff accounts are promoted
  /// by an administrator (the Firestore rules block anything else).
  ///
  /// If the profile cannot be written, the half-created auth account is
  /// deleted so the user can simply try again.
  Future<void> registerStudent({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    // Defense in depth: the form already checks this, but the service must
    // never create an account for anyone outside the university, even if
    // called from somewhere else.
    if (!normalizedEmail.endsWith('@${Validators.aluDomain}')) {
      throw AppException(
        'Use your ALU student email (@${Validators.aluDomain}) to register.',
      );
    }

    final credential = await _auth
        .createUserWithEmailAndPassword(
          email: normalizedEmail,
          password: password,
        )
        .timeout(_timeout);

    final user = credential.user;
    if (user == null) {
      throw FirebaseAuthException(code: 'unknown');
    }

    try {
      await user.updateDisplayName(fullName.trim());
      await _db.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'fullName': fullName.trim(),
        'email': normalizedEmail,
        'role': 'student',
        'createdAt': FieldValue.serverTimestamp(),
      }).timeout(_timeout);
      // Best-effort: registration still succeeds even if this fails (e.g. the
      // user can ask to resend it from the verification screen).
      try {
        await user.sendEmailVerification().timeout(_timeout);
      } catch (_) {}
    } catch (_) {
      // Roll back so we never leave an account without a profile.
      try {
        await user.delete();
      } catch (_) {
        await _auth.signOut();
      }
      rethrow;
    }
  }

  /// Re-sends the verification link to the signed-in user's email.
  Future<void> sendEmailVerification() async {
    final user = _auth.currentUser;
    if (user == null) return;
    await user.sendEmailVerification().timeout(_timeout);
  }

  /// Reloads the signed-in user from Firebase so a just-verified email is
  /// reflected in [currentUser]. Firebase does not push this change itself.
  Future<User?> reloadUser() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    await user.reload().timeout(_timeout);
    return _auth.currentUser;
  }

  Future<void> sendPasswordReset(String email) {
    return _auth
        .sendPasswordResetEmail(email: email.trim())
        .timeout(_timeout);
  }

  Future<void> logout() => _auth.signOut();
}
