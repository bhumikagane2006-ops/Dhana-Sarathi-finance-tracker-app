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
      default:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDel1RYMadeAvWmI-2RNNykvv4vBTmyM0Y',
    appId: '1:1070975979323:web:d9ccabbb8a54328121f11e',
    messagingSenderId: '1070975979323',
    projectId: 'financetacker-dhansarathi',
    authDomain: 'financetacker-dhansarathi.firebaseapp.com',
    storageBucket: 'financetacker-dhansarathi.firebasestorage.app',
    measurementId: 'G-NJT1TKFHWV',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDel1RYMadeAvWmI-2RNNykvv4vBTmyM0Y',
    appId: '1:1070975979323:web:d9ccabbb8a54328121f11e',
    messagingSenderId: '1070975979323',
    projectId: 'financetacker-dhansarathi',
    storageBucket: 'financetacker-dhansarathi.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDel1RYMadeAvWmI-2RNNykvv4vBTmyM0Y',
    appId: '1:1070975979323:web:d9ccabbb8a54328121f11e',
    messagingSenderId: '1070975979323',
    projectId: 'financetacker-dhansarathi',
    storageBucket: 'financetacker-dhansarathi.firebasestorage.app',
  );
}