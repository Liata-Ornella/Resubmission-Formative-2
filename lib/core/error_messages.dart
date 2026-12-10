import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import 'app_exception.dart';

/// Converts any error thrown by Firebase, the network, the image picker or our
/// own services into a short message that can be shown to the user.
///
/// Keeping this mapping in ONE place means every screen reports errors in the
/// same consistent wording, and raw technical text never reaches the UI.
String friendlyError(Object error) {
  // Log the technical details for debugging; the user sees the friendly text.
  debugPrint('[CampusCare] ${error.runtimeType}: $error');

  if (error is AppException) return error.message;

  // FirebaseAuthException extends FirebaseException, so check it first.
  if (error is FirebaseAuthException) return _authMessage(error.code);
  if (error is FirebaseException) return _firestoreMessage(error.code);

  if (error is TimeoutException) {
    return 'The request took too long. Check your internet connection and try again.';
  }
    if (error is http.ClientException) {
    return 'No internet connection. Please reconnect and try again.';
  }
  if (error is PlatformException) return _platformMessage(error.code);

  return 'Something went wrong. Please try again.';
}

String _authMessage(String code) {
  switch (code) {
    case 'invalid-email':
      return 'Please enter a valid email address.';
    case 'user-disabled':
      return 'This account has been disabled. Contact campus administration.';
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
    case 'INVALID_LOGIN_CREDENTIALS':
      return 'Incorrect email or password.';
    case 'email-already-in-use':
      return 'An account already exists with this email. Try logging in instead.';
    case 'weak-password':
      return 'Password is too weak. Use at least 8 characters with a number.';
    case 'too-many-requests':
      return 'Too many attempts. Please wait a few minutes and try again.';
    case 'network-request-failed':
      return 'No internet connection. Please reconnect and try again.';
    case 'operation-not-allowed':
      return 'Email sign-in is not enabled for this app.';
    case 'requires-recent-login':
      return 'Please log in again to continue.';
    default:
      return 'Authentication failed. Please try again.';
  }
}

String _firestoreMessage(String code) {
  switch (code) {
    case 'permission-denied':
      return "You don't have permission to do that.";
    case 'unavailable':
      return 'The service is unavailable right now. Check your connection and try again.';
    case 'deadline-exceeded':
      return 'The request took too long. Please try again.';
    case 'not-found':
      return 'This record no longer exists.';
    case 'unauthenticated':
      return 'Your session has expired. Please log in again.';
    case 'resource-exhausted':
      return 'Too many requests right now. Please try again shortly.';
    default:
      return 'Could not reach the database. Please try again.';
  }
}

String _platformMessage(String code) {
  switch (code) {
    case 'camera_access_denied':
      return 'Camera permission was denied. Enable it in your phone settings to take photos.';
    case 'photo_access_denied':
      return 'Photo library permission was denied. Enable it in your phone settings.';
    case 'no_available_camera':
      return 'No camera is available on this device.';
    default:
      return 'Could not access the camera or gallery.';
  }
}
