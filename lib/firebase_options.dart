// File generated for BandAr Firebase project `bandar-studio-finder`.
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
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyD7gNj90hYSiOOGn9lMwAIXtcBOPjE1p_U',
    appId: '1:666249789649:web:1e3104a3d4f74fdd7ec5f0',
    messagingSenderId: '666249789649',
    projectId: 'bandar-studio-finder',
    authDomain: 'bandar-studio-finder.firebaseapp.com',
    storageBucket: 'bandar-studio-finder.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDEosBHR_fbaRPC4RrA8FtWlP6s-F1iw_8',
    appId: '1:666249789649:android:274812023d6deaa47ec5f0',
    messagingSenderId: '666249789649',
    projectId: 'bandar-studio-finder',
    storageBucket: 'bandar-studio-finder.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCBg3g1k4mkNyhKSqaXwY6xV9PAZbwXOH4',
    appId: '1:666249789649:ios:7b471a8a754db5c07ec5f0',
    messagingSenderId: '666249789649',
    projectId: 'bandar-studio-finder',
    storageBucket: 'bandar-studio-finder.firebasestorage.app',
    iosBundleId: 'com.example.bandarProject',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyCBg3g1k4mkNyhKSqaXwY6xV9PAZbwXOH4',
    appId: '1:666249789649:ios:7b471a8a754db5c07ec5f0',
    messagingSenderId: '666249789649',
    projectId: 'bandar-studio-finder',
    storageBucket: 'bandar-studio-finder.firebasestorage.app',
    iosBundleId: 'com.example.bandarProject',
  );

  // Windows uses the web app configuration for Firebase JS SDK compatibility.
  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyD7gNj90hYSiOOGn9lMwAIXtcBOPjE1p_U',
    appId: '1:666249789649:web:1e3104a3d4f74fdd7ec5f0',
    messagingSenderId: '666249789649',
    projectId: 'bandar-studio-finder',
    authDomain: 'bandar-studio-finder.firebaseapp.com',
    storageBucket: 'bandar-studio-finder.firebasestorage.app',
  );
}
