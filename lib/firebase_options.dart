import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions? get currentPlatform {
    if (kIsWeb) {
      return web;
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return null;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCpgqeVFzmKYTfkmWdUdiDc1mFcvABhMuI',
    appId: '1:961745644453:web:3d0b4aabc351791adbd64c',
    messagingSenderId: '961745644453',
    projectId: 'trust-me-bro-ff9d1',
    authDomain: 'trust-me-bro-ff9d1.firebaseapp.com',
    storageBucket: 'trust-me-bro-ff9d1.firebasestorage.app',
    databaseURL:
        'https://trust-me-bro-ff9d1-default-rtdb.asia-southeast1.firebasedatabase.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCpgqeVFzmKYTfkmWdUdiDc1mFcvABhMuI',
    appId: '1:961745644453:android:7fe9a8d9bc5d78e4dbd64c',
    messagingSenderId: '961745644453',
    projectId: 'trust-me-bro-ff9d1',
    databaseURL:
        'https://trust-me-bro-ff9d1-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'trust-me-bro-ff9d1.firebasestorage.app',
  );
}