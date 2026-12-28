// Generated from Firebase CLI apps:sdkconfig for project konecta-abuja-app.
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
        return ios;
      default:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBK9cWZrHAhA5Wd1rN8HTxVjkoeNZbkRRg',
    appId: '1:433126968833:web:25f941096eb83b405e7a00',
    messagingSenderId: '433126968833',
    projectId: 'konecta-abuja-app',
    authDomain: 'konecta-abuja-app.firebaseapp.com',
    storageBucket: 'konecta-abuja-app.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBz7y4xFztZa1dtwhE8zTVymKjmwlza0M0',
    appId: '1:433126968833:android:2209ef810e1805295e7a00',
    messagingSenderId: '433126968833',
    projectId: 'konecta-abuja-app',
    storageBucket: 'konecta-abuja-app.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBIlxzeiFzymc0zRMPEbfOJuqFqZJhXNcQ',
    appId: '1:433126968833:ios:c5d04ba1d38d08bb5e7a00',
    messagingSenderId: '433126968833',
    projectId: 'konecta-abuja-app',
    storageBucket: 'konecta-abuja-app.firebasestorage.app',
    iosBundleId: 'com.konecta.app',
  );
}
