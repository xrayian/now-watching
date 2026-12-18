# Setup

Everything you need to build, configure and release now Watching. For a non-technical overview, see the [README](README.md).

## Requirements

- Flutter (latest stable) and Dart 3
- JDK 21 for Android builds, Xcode for iOS
- A TMDB account for the catalogue, and a Firebase project for accounts and sync (both optional for a first run)

## Run it

```bash
flutter pub get
flutter run
```

With no configuration the app runs in guest mode, keeps your library on the device and uses a small bundled sample catalogue.

## Configuration

Configuration is passed at build time with `--dart-define`, or with `--dart-define-from-file` pointing at a JSON file of the same keys. Nothing secret is committed, and `build-config.json` is ignored by git.

```bash
flutter run --dart-define-from-file=build-config.json
```

| Key | Used for |
| --- | --- |
| `TMDB_READ_TOKEN` | TMDB API read access token. Without it the app uses the bundled sample catalogue. |
| `FIREBASE_PROJECT_ID`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_STORAGE_BUCKET` | Firebase project |
| `FIREBASE_ANDROID_API_KEY`, `FIREBASE_ANDROID_APP_ID` | Firebase Android app |
| `FIREBASE_IOS_API_KEY`, `FIREBASE_IOS_APP_ID`, `FIREBASE_IOS_BUNDLE_ID` | Firebase iOS app |
| `GOOGLE_SERVER_CLIENT_ID`, `GOOGLE_IOS_CLIENT_ID` | Google sign-in |
| `APPLE_SIGN_IN` | Set to `true` once Sign in with Apple is set up. In CI it is a repository variable. |
| `OMDB_API_KEY` | IMDb and Rotten Tomatoes scores from OMDb. Without it those scores are hidden. |
| `MAL_CLIENT_ID` | MyAnimeList client ID for importing a list by username. Without it MyAnimeList imports from an export file only. |
| `UPDATE_CHANNEL` | Where the app looks for updates: `github` (the default on Android), `play` or `none`. In CI it is a repository variable. |
| `UPDATE_REPO` | The repository whose releases the update check reads. Defaults to `xrayian/now-watching`. |
| `APP_VERSION` | The installed version the update check compares against. CI sets it from `pubspec.yaml`. |

Without the Firebase keys the app runs in guest mode.

### Firebase

1. Create a Firebase project and add an Android app and an iOS app with the app's package and bundle IDs.
2. Turn on Authentication with the Google, Apple and Email providers you want.
3. Create a Cloud Firestore database. Each user's library is stored under their own user document, and the franchise catalogue under `catalog/franchises`.
4. Copy the values from the Firebase app settings into the keys above. The app reads them at build time, so `google-services.json` and `GoogleService-Info.plist` are not needed in the repo.
5. For Google sign-in on Android, add your signing key's SHA-1 and SHA-256 fingerprints to the Android app in Firebase.

### Review scores and imports

- **OMDb:** get a free key at omdbapi.com. The free plan allows 1,000 lookups a day, and scores are cached on the device.
- **MyAnimeList:** create a client at myanimelist.net/apiconfig. The app only reads public lists, so the redirect URL can be the repository's address.
- AniList, Letterboxd and IMDb imports need no keys.

### Updates

On Android the app checks this repository's latest release at most every 12 hours and offers the APK when a newer version is out. When the app moves to Google Play, set `UPDATE_CHANNEL` to `play` and add a Play source in `lib/data/sources/update_source.dart`; the rest of the update flow stays the same.

## GitHub Actions

| Workflow | When it runs | What it does |
| --- | --- | --- |
| CI | Pushes to `dev`, `staging` and `feat-` branches, and pull requests | Analyses, tests and builds the APK; also builds iOS without signing on pull requests to `main` |
| Release | Every push to `main` | Builds a signed APK and publishes a release tagged with the version in `pubspec.yaml` |
| Franchises | Mondays at 03:00 UTC, or by hand | Rebuilds the franchise list from TMDB and publishes it to Firestore |
| Create signing key | By hand, once | Creates the release signing key and stores it as secrets |

### Secrets and variables

Add these under **Settings > Secrets and variables > Actions**.

| Name | Kind | Used by |
| --- | --- | --- |
| `TMDB_READ_TOKEN` and the Firebase and Google keys above | Secrets | CI, Release, Franchises |
| `APPLE_SIGN_IN`, `UPDATE_CHANNEL` | Variables | CI, Release |
| `OMDB_API_KEY`, `MAL_CLIENT_ID` | Secrets | CI, Release |
| `FIREBASE_SERVICE_ACCOUNT` | Secret | Franchises: the JSON key of a Firebase service account that can write to Firestore |
| `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | Secrets | Release signing |

### Signing key

Releases are signed with the key in the four `ANDROID_` secrets. Without them the APK uses a debug key, and a new version won't install over the old one.

To create the key once:

1. Create a fine-grained personal access token for this repository only, with **Secrets: Read and write** and a short expiry.
2. Save it as a repository secret named `SIGNING_SETUP_TOKEN`.
3. Run **Create signing key** from the Actions tab. It saves the four secrets and refuses to run if a key already exists.
4. Download the `signing-key-backup` artifact, store it somewhere safe and private, then delete the artifact.
5. Delete the `SIGNING_SETUP_TOKEN` secret and the token.

Losing the key means existing installs can't be updated. If the app goes on Google Play, enrol in Play App Signing so this becomes an upload key that Google can reset.

## Franchise catalogue

`tool/franchises/build.py` builds the franchise list from TMDB collections and the seeds in `tool/franchises/seeds.json`, ranked by popularity. `tool/franchises/publish.py` writes it to Firestore. Both need Python 3; publishing also needs `firebase-admin`.

```bash
TMDB_READ_TOKEN=... python tool/franchises/build.py franchises.json
FIREBASE_SERVICE_ACCOUNT="$(cat service-account.json)" python tool/franchises/publish.py franchises.json
```

Never commit the service account file.

## Branches

| Branch | Purpose |
| --- | --- |
| `main` | Released versions. Every push builds the APK and publishes a GitHub release. |
| `staging` | The next release candidate. |
| `dev` | Integration branch. Finished features merge here. |
| `feat-<name>` | One feature or fix each, branched from `dev`. |

Changes flow `feat-<name>` → `dev` → `staging` → `main` through pull requests. See [AGENTS.md](AGENTS.md) for the full rules.
