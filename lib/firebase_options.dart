import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

class DefaultFirebaseOptions {
  const DefaultFirebaseOptions._();

  static const googleAppleClientId =
      '540381179937-sioie8r74k6i6o2mc3r901o9bcv552v7.apps.googleusercontent.com';
  static const googleWebClientId =
      '540381179937-brbd3blvulfi32pu35l1eeiq7hiijphp.apps.googleusercontent.com';
  static const googleReversedAppleClientId =
      'com.googleusercontent.apps.540381179937-sioie8r74k6i6o2mc3r901o9bcv552v7';

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      default:
        return web;
    }
  }

  static bool get isConfigured {
    final options = currentPlatform;
    return options.apiKey.isNotEmpty &&
        options.appId.isNotEmpty &&
        options.projectId != 'brick-placeholder';
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAsy9eum5bKu1UnZGVxlQJADLB4t060cZk',
    appId: '1:540381179937:web:1c0e56c60309cd93ceb360',
    messagingSenderId: '540381179937',
    projectId: 'brick-c8c21',
    authDomain: 'brick-c8c21.firebaseapp.com',
    storageBucket: 'brick-c8c21.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCpmVqUj0hYpXUXoWd3BhAzP3Z86BJFDGM',
    appId: '1:540381179937:android:b74b082ef8c0c373ceb360',
    messagingSenderId: '540381179937',
    projectId: 'brick-c8c21',
    storageBucket: 'brick-c8c21.firebasestorage.app',
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCzzOewzyIRajVyNpOnTQ-kqKV_kSBss3k',
    appId: '1:540381179937:ios:5dd1f93c329f2e35ceb360',
    messagingSenderId: '540381179937',
    projectId: 'brick-c8c21',
    storageBucket: 'brick-c8c21.firebasestorage.app',
    iosBundleId: 'com.almondapps.brick',
  );
  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyCzzOewzyIRajVyNpOnTQ-kqKV_kSBss3k',
    appId: '1:540381179937:ios:abd71a12d04d0407ceb360',
    messagingSenderId: '540381179937',
    projectId: 'brick-c8c21',
    storageBucket: 'brick-c8c21.firebasestorage.app',
    iosBundleId: 'com.example.brick',
  );
}
