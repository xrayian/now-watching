import 'package:flutter/foundation.dart';

abstract final class Env {
  static const tmdbReadToken = String.fromEnvironment('TMDB_READ_TOKEN');
  static const firebaseApiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const firebaseProjectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const firebaseMessagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );
  static const firebaseStorageBucket = String.fromEnvironment(
    'FIREBASE_STORAGE_BUCKET',
  );
  static const firebaseAndroidAppId = String.fromEnvironment(
    'FIREBASE_ANDROID_APP_ID',
  );
  static const firebaseIosAppId = String.fromEnvironment('FIREBASE_IOS_APP_ID');
  static const firebaseIosBundleId = String.fromEnvironment(
    'FIREBASE_IOS_BUNDLE_ID',
  );
  static const googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );
  static const googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
  );

  static bool get hasTmdb => tmdbReadToken.isNotEmpty;

  static String get firebaseAppId =>
      defaultTargetPlatform == TargetPlatform.iOS
      ? firebaseIosAppId
      : firebaseAndroidAppId;

  static bool get hasFirebase =>
      firebaseApiKey.isNotEmpty &&
      firebaseProjectId.isNotEmpty &&
      firebaseMessagingSenderId.isNotEmpty &&
      firebaseAppId.isNotEmpty;

  static bool get hasGoogleSignIn =>
      hasFirebase &&
      (defaultTargetPlatform == TargetPlatform.iOS
          ? googleIosClientId.isNotEmpty
          : googleServerClientId.isNotEmpty);
}
