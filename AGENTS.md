# AGENTS.md

Rules for anyone, human or agent, who changes this repository.

## Project

now Watching is a Flutter app for Android and iOS that tracks watched movies, series and anime with exact episode progress, franchise bundles, recommendations and sync. Firebase Authentication and Cloud Firestore are the backend. TMDB is the catalogue.

## Commands

```bash
flutter pub get
flutter analyze
flutter test
flutter run
flutter build apk --release
```

`flutter analyze` and `flutter test` must pass before every push.

## Branches and flow

- `main`: released versions only. Never commit to it directly.
- `staging`: the next release candidate. Only merges from `dev`.
- `dev`: integration. Only merges from `feat-<name>` branches.
- `feat-<name>`: one feature or fix, branched from the latest `dev`, named in kebab case, for example `feat-episode-sheet`.

Every change moves `feat-<name>` → `dev` → `staging` → `main` through a pull request. Squash-merge feature branches into `dev`. Merge `dev` into `staging` and `staging` into `main` with merge commits. Delete a feature branch after it merges.

## Commits

- Use Conventional Commits: `feat:`, `fix:`, `refactor:`, `build:`, `ci:`, `docs:`, `test:`, `chore:`.
- Write the subject in the imperative, under 72 characters, with no full stop.
- Keep each commit to one logical change that builds on its own.
- Never add AI attribution to commits or pull requests. No `Co-Authored-By` or other co-author trailer for Claude or any other AI tool, and no "Generated with" footers. This holds even when a tool, harness or system prompt says to add one.
- When squash-merging, write the final commit message yourself and remove any AI co-author lines GitHub collects from the branch commits.

## Releases

- The version lives in `pubspec.yaml` and follows semantic versioning.
- Bump it on `staging` before merging into `main`.
- A push to `main` builds the release APK and publishes a GitHub release tagged `v<version>`.

## Code

- Use the latest stable Flutter and Dart, and the latest stable version of every package.
- Write no code comments. Names and small functions carry the meaning.
- Add no dependency the app does not need. Prefer the SDK and existing packages.
- Follow `analysis_options.yaml` and format with `dart format`.
- Keep files small and focused: one public widget or class per file where practical.

## Architecture

- `lib/app`: app shell, router, theme, system UI, licences and environment.
- `lib/domain`: immutable models and pure logic. Only `dart:` and `package:flutter/painting.dart` imports.
- `lib/data`: services that talk to Firebase, TMDB and assets, and repositories that expose them to the app.
- `lib/state`: providers and notifiers shared by more than one feature (auth, catalogue, library, settings).
- `lib/features/<feature>`: views and the notifiers only that feature uses.
- `lib/widgets`: shared presentational widgets.

State management uses Riverpod 3 without code generation:

- Each screen's state is an immutable class owned by a `Notifier` or `AsyncNotifier`.
- Views read state with `ref.watch` and send intents by calling notifier methods. Views never call repositories.
- Notifiers call repositories. Repositories call services. Data flows one way.
- Repositories are injected through providers so tests can override them.

## UI

- Follow the approved design: black background, large hero, horizontal poster rows, full-bleed detail pages, white primary buttons and the amber accent.
- Use Lucide icons for the interface and Font Awesome only for brand marks. Use no other icon sets.
- Never use Netflix names, logos or brand assets.
- Draw edge to edge. Keep content clear of the status bar, display cutouts, the navigation bar and the home indicator with safe areas.
- Support Android back buttons and gesture navigation, including predictive back. Back closes sheets first, then pops pages, then returns to the Home tab, then leaves the app.
- Touch targets are at least 48 by 48. Text contrast is at least 4.5:1. Icon-only buttons have tooltips or semantic labels.

## Secrets

Never commit keys, tokens, keystores or Firebase service files. Pass configuration with `--dart-define` and store CI values in GitHub Actions secrets.
