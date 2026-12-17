import 'package:firebase_core/firebase_core.dart';

import '../app/env.dart';

abstract final class FirebaseBootstrap {
  static Future<bool> init() async {
    if (!Env.hasFirebase) return false;
    try {
      await Firebase.initializeApp(
        options: FirebaseOptions(
          apiKey: Env.firebaseApiKey,
          appId: Env.firebaseAppId,
          messagingSenderId: Env.firebaseMessagingSenderId,
          projectId: Env.firebaseProjectId,
          storageBucket: Env.firebaseStorageBucket.isEmpty
              ? null
              : Env.firebaseStorageBucket,
          iosBundleId: Env.firebaseIosBundleId.isEmpty
              ? null
              : Env.firebaseIosBundleId,
        ),
      );
      return true;
    } on Exception {
      return false;
    }
  }
}
