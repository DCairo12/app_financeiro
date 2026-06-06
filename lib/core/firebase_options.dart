import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android: return android;
      default: return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCfKECXcljOmYaUq_SPiBv0TWFnfa6dbVs',
    appId: '1:290185542044:web:b8c31a2bf074dcf67f7059',
    messagingSenderId: '290185542044',
    projectId: 'app-financeiro-efd11',
    authDomain: 'app-financeiro-efd11.firebaseapp.com',
    storageBucket: 'app-financeiro-efd11.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCfKECXcljOmYaUq_SPiBv0TWFnfa6dbVs',
    appId: '1:290185542044:android:b8c31a2bf074dcf67f7059',
    messagingSenderId: '290185542044',
    projectId: 'app-financeiro-efd11',
    storageBucket: 'app-financeiro-efd11.firebasestorage.app',
  );
}
