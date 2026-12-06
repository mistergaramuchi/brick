import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';

class FirebaseBootstrap {
  const FirebaseBootstrap._();

  static Future<bool> initializeIfConfigured() async {
    final options = DefaultFirebaseOptions.currentPlatform;
    if (!_optionsLookConfigured(options)) return false;
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: options);
    }
    return true;
  }

  static bool _optionsLookConfigured(FirebaseOptions options) {
    return options.apiKey.isNotEmpty &&
        options.appId.isNotEmpty &&
        options.messagingSenderId.isNotEmpty &&
        options.projectId.isNotEmpty &&
        options.projectId != 'brick-placeholder';
  }
}
