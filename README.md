<img src=".github/icon.png" width="96" alt="now Watching icon">

# now Watching

Track every movie, series and anime you've watched, down to the exact episode and the minute you stopped. Tick off whole franchises in one go, get picks based on what you have and haven't seen, and keep your history in sync across devices.

Built with Flutter for Android and iOS, on Firebase.

## Features

- **Exact progress:** mark single episodes, whole seasons, or everything up to an episode, and save where you stopped inside one.
- **Full details:** every show, film, season and episode has its synopsis, runtime, cast and credits.
- **Franchise bundles:** cinematic universes grouped by release or story order, with phases you can mark in one tap.
- **Picks for you:** recommendations from your history, gaps in franchises you've started, and what comes next.
- **Library:** watching, watched, my list and dropped, with stats.
- **Accounts:** Google, Apple and email sign-in through Firebase Authentication, with your library in Cloud Firestore.
- **Sync:** MyAnimeList, Trakt and AniList, plus imports from Letterboxd and IMDb.

## Tech stack

| Area | Choice |
| --- | --- |
| Framework | Flutter (latest stable), Dart 3 |
| State and DI | Riverpod 3 (`Notifier` and `AsyncNotifier`, no code generation) |
| Navigation | go_router with a stateful shell for the tabs |
| Backend | Firebase Authentication, Cloud Firestore |
| Catalogue | TMDB API, with a bundled sample catalogue when no token is set |
| Icons | Lucide for the interface, Font Awesome brand icons for brands |

## Architecture

The app follows Flutter's recommended layered architecture with unidirectional data flow.

```
lib/
  app/        app shell, router, theme, system UI, licences, environment
  domain/     immutable models and pure logic (progress, recommendations)
  data/       services (Firebase, TMDB, assets) and repositories
  state/      providers and notifiers shared across screens
  features/   one folder per screen: view widgets and their Riverpod notifiers
  widgets/    shared presentational widgets
```

- Views only render state and send intents to notifiers.
- Notifiers hold immutable state, call repositories and never touch Flutter widgets.
- Repositories are the single source of truth for each kind of data and hide where it comes from.

## Branches

| Branch | Purpose |
| --- | --- |
| `main` | Released versions. Every push builds the APK and publishes a GitHub release. |
| `staging` | The next release candidate. |
| `dev` | Integration branch. Finished features merge here. |
| `feat-<name>` | One feature or fix each, branched from `dev`. |

Changes always flow `feat-<name>` → `dev` → `staging` → `main` through pull requests. See [AGENTS.md](AGENTS.md) for the full rules.

## Getting started

```bash
flutter pub get
flutter run
```

### Configuration

Configuration is passed at build time with `--dart-define`. Nothing secret is committed.

| Key | Used for |
| --- | --- |
| `TMDB_READ_TOKEN` | TMDB API read access token. Without it the app uses the bundled sample catalogue. |
| `FIREBASE_PROJECT_ID`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_STORAGE_BUCKET` | Firebase project |
| `FIREBASE_ANDROID_API_KEY`, `FIREBASE_ANDROID_APP_ID` | Firebase Android app |
| `FIREBASE_IOS_API_KEY`, `FIREBASE_IOS_APP_ID`, `FIREBASE_IOS_BUNDLE_ID` | Firebase iOS app |
| `GOOGLE_SERVER_CLIENT_ID`, `GOOGLE_IOS_CLIENT_ID` | Google sign-in |
| `APPLE_SIGN_IN` | Set to `true` once Sign in with Apple is set up. In CI it is a repository variable. |

Without the Firebase keys the app runs in guest mode and keeps your library on the device.

## Releases

Every push to `main` builds a release APK with GitHub Actions and attaches it to a new release on the Releases tab, tagged with the version in `pubspec.yaml`.

### Signing key

Releases are signed with the key in the `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and `ANDROID_KEY_PASSWORD` secrets. Without them the APK uses a debug key, and a new version won't install over the old one.

To create the key once:

1. Create a fine-grained personal access token for this repository only, with **Secrets: Read and write** and a short expiry.
2. Save it as a repository secret named `SIGNING_SETUP_TOKEN`.
3. Run **Create signing key** from the Actions tab. It saves the four secrets and refuses to run if a key already exists.
4. Download the `signing-key-backup` artifact, store it somewhere safe and private, then delete the artifact.
5. Delete the `SIGNING_SETUP_TOKEN` secret and the token.

Losing the key means existing installs can't be updated. If the app goes on Google Play, enrol in Play App Signing so this becomes an upload key that Google can reset.

## Credits

- [Lucide](https://lucide.dev) icons, ISC licence. Some icons come from [Feather](https://feathericons.com), MIT licence.
- [Font Awesome Free](https://fontawesome.com) brand icons, CC BY 4.0. Font Awesome fonts are under the SIL OFL 1.1 and its code under the MIT licence.
- This product uses the TMDB API but is not endorsed or certified by TMDB.

Full notices are in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and on the app's Open source licences screen.
