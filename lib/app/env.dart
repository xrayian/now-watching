import 'package:flutter/foundation.dart';

abstract final class Env {
  static const tmdbReadToken = String.fromEnvironment('TMDB_READ_TOKEN');
  static const omdbApiKey = String.fromEnvironment('OMDB_API_KEY');
  static const firebaseAndroidApiKey = String.fromEnvironment(
    'FIREBASE_ANDROID_API_KEY',
  );
  static const firebaseIosApiKey = String.fromEnvironment(
    'FIREBASE_IOS_API_KEY',
  );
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

  static const appleSignIn = bool.fromEnvironment('APPLE_SIGN_IN');

  static const malClientId = String.fromEnvironment('MAL_CLIENT_ID');
  static const traktClientId = String.fromEnvironment('TRAKT_CLIENT_ID');

  static const appVersion = String.fromEnvironment('APP_VERSION');
  static const updateChannel = String.fromEnvironment('UPDATE_CHANNEL');
  static const updateRepo = String.fromEnvironment(
    'UPDATE_REPO',
    defaultValue: 'xrayian/now-watching',
  );

  static bool get hasMal => malClientId.isNotEmpty;
  static bool get hasTrakt => traktClientId.isNotEmpty;

  static bool get hasTmdb => tmdbReadToken.isNotEmpty;

  static bool get hasOmdb => omdbApiKey.isNotEmpty;

  static String get firebaseApiKey =>
      defaultTargetPlatform == TargetPlatform.iOS
      ? firebaseIosApiKey
      : firebaseAndroidApiKey;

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
