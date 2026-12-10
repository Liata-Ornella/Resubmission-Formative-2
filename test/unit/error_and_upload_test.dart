import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:incident_report/core/app_exception.dart';
import 'package:incident_report/core/error_messages.dart';
import 'package:incident_report/core/formatting.dart';
import 'package:incident_report/services/image_upload_service.dart';

void main() {
  group('friendlyError', () {
    test('maps authentication codes to readable messages', () {
      expect(
        friendlyError(FirebaseAuthException(code: 'invalid-credential')),
        'Incorrect email or password.',
      );
      expect(
        friendlyError(FirebaseAuthException(code: 'network-request-failed')),
        contains('No internet connection'),
      );
    });

    test('maps Firestore permission errors', () {
      expect(
        friendlyError(
          FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
        ),
        "You don't have permission to do that.",
      );
    });

    test('passes AppException messages through unchanged', () {
      expect(friendlyError(const AppException('Custom message')), 'Custom message');
    });

    test('handles timeouts and unknown errors', () {
      expect(friendlyError(TimeoutException('slow')), contains('too long'));
      expect(friendlyError(Exception('boom')), 'Something went wrong. Please try again.');
    });
  });

  group('ImageUploadService.validate', () {
    test('accepts a normal JPG under 5 MB', () {
      expect(
        ImageUploadService.validate(path: 'photo.jpg', sizeInBytes: 800000),
        isNull,
      );
    });

    test('rejects files that are too large, empty or not images', () {
      expect(
        ImageUploadService.validate(path: 'photo.jpg', sizeInBytes: 6 * 1024 * 1024),
        contains('5 MB'),
      );
      expect(
        ImageUploadService.validate(path: 'photo.png', sizeInBytes: 0),
        isNotNull,
      );
      expect(
        ImageUploadService.validate(path: 'report.pdf', sizeInBytes: 1000),
        isNotNull,
      );
    });
  });

  group('relativeTime', () {
    final now = DateTime(2026, 11, 27, 12, 0);

    test('formats recent times', () {
      expect(relativeTime(null), 'Just now');
      expect(relativeTime(now.subtract(const Duration(minutes: 5)), now: now), '5 min ago');
      expect(relativeTime(now.subtract(const Duration(hours: 3)), now: now), '3 h ago');
      expect(relativeTime(now.subtract(const Duration(days: 1)), now: now), '1 day ago');
    });
  });
}
