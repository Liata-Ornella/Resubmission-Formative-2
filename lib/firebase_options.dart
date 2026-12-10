// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are only configured for Android and web.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyA9DduVLLCjPozvClhGoJPE77g50D8IPTc',
    appId: '1:1074893063347:web:f24606bc35e94842c01cc6',
    messagingSenderId: '1074893063347',
    projectId: 'campuscare-a08d4',
    authDomain: 'campuscare-a08d4.firebaseapp.com',
    storageBucket: 'campuscare-a08d4.firebasestorage.app',
    measurementId: 'G-MHYYP8MQVV',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCyUqbyaAUpWHA7w3KUq5uv4zqngvVZgMM',
    appId: '1:1074893063347:android:b3fd704f6cf28419c01cc6',
    messagingSenderId: '1074893063347',
    projectId: 'campuscare-a08d4',
    storageBucket: 'campuscare-a08d4.firebasestorage.app',
  );
}
