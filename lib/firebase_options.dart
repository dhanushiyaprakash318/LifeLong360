import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Example:
/// ```dart
/// import 'firebase_options.dart';
/// // ...
/// await Firebase.initializeApp(
///   options: DefaultFirebaseOptions.currentPlatform,
/// );
/// ```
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
    apiKey: 'AIzaSyDhuXdmivhXrjEnrWtg4bO_vFhgZ0ZWS-8',
    appId: '1:245414959539:web:b7b347b003359d79c2d3c6',
    messagingSenderId: '245414959539',
    projectId: 'lifeline360-669f9',
    authDomain: 'lifeline360-669f9.firebaseapp.com',
    storageBucket: 'lifeline360-669f9.firebasestorage.app',
    measurementId: 'G-7WZCNW7ZGS',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDa-O3VHePAylbKCCbJc2eVWRxnZP3rxRM',
    appId: '1:245414959539:android:f79d84ee6cc8d1fcc2d3c6',
    messagingSenderId: '245414959539',
    projectId: 'lifeline360-669f9',
    storageBucket: 'lifeline360-669f9.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'PLACEHOLDER_IOS_API_KEY',
    appId: '1:1234567890:ios:abcdef',
    messagingSenderId: '1234567890',
    projectId: 'lifeline360-placeholder',
    storageBucket: 'lifeline360-placeholder.appspot.com',
    iosBundleId: 'com.example.lifeline360',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'PLACEHOLDER_MACOS_API_KEY',
    appId: '1:1234567890:ios:abcdef',
    messagingSenderId: '1234567890',
    projectId: 'lifeline360-placeholder',
    storageBucket: 'lifeline360-placeholder.appspot.com',
    iosBundleId: 'com.example.lifeline360',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'PLACEHOLDER_WINDOWS_API_KEY',
    appId: '1:1234567890:web:abcdef',
    messagingSenderId: '1234567890',
    projectId: 'lifeline360-placeholder',
    authDomain: 'lifeline360-placeholder.firebaseapp.com',
    storageBucket: 'lifeline360-placeholder.appspot.com',
  );
}
