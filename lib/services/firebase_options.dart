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
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'WEB_API_KEY',
    appId: 'WEB_APP_ID',
    messagingSenderId: 'WEB_SENDER_ID',
    projectId: 'maak-project',
    authDomain: 'maak-project.firebaseapp.com',
    databaseURL: 'https://maak-project.firebaseio.com',
    storageBucket: 'maak-project.appspot.com',
    measurementId: 'MEASUREMENT_ID',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDqWoKNFvDn65S6VZljZnPvXA2Rkul7934',
    appId: '1:895972871652:android:fdc10de587f20ce08b8bf1',
    messagingSenderId: '895972871652',
    projectId: 'maak-d4c7c',
    databaseURL: 'https://maak-d4c7c.firebaseio.com',
    storageBucket: 'maak-d4c7c.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'iOS_API_KEY',
    appId: 'iOS_APP_ID',
    messagingSenderId: 'iOS_SENDER_ID',
    projectId: 'maak-project',
    databaseURL: 'https://maak-project.firebaseio.com',
    storageBucket: 'maak-project.appspot.com',
    iosBundleId: 'maak.fixz',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'macOS_API_KEY',
    appId: 'macOS_APP_ID',
    messagingSenderId: 'macOS_SENDER_ID',
    projectId: 'maak-project',
    databaseURL: 'https://maak-project.firebaseio.com',
    storageBucket: 'maak-project.appspot.com',
    iosBundleId: 'maak.fixz',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'WINDOWS_API_KEY',
    appId: 'WINDOWS_APP_ID',
    messagingSenderId: 'WINDOWS_SENDER_ID',
    projectId: 'maak-project',
    databaseURL: 'https://maak-project.firebaseio.com',
    storageBucket: 'maak-project.appspot.com',
  );
}
