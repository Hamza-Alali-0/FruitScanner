import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      // If you later add iOS config, add it here.
      default:
        return android;
    }
  }

  // Web (Chrome) config from Firebase Console.
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBoqPBnazLAejsQnfZiEGm9MD75K259tvs',
    appId: '1:64412243352:web:83baf7db2cf95050dc07ed',
    messagingSenderId: '64412243352',
    projectId: 'lensify-710bb',
    authDomain: 'lensify-710bb.firebaseapp.com',
    storageBucket: 'lensify-710bb.firebasestorage.app',
    measurementId: 'G-D4CNL1JZBT',
  );

  // Android config derived from android/app/google-services.json.
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDXKTxo5xqian3kd4FlWjuj7_GnAdw4mGA',
    appId: '1:64412243352:android:21c1ba95e81d4048dc07ed',
    messagingSenderId: '64412243352',
    projectId: 'lensify-710bb',
    storageBucket: 'lensify-710bb.firebasestorage.app',
  );
}
