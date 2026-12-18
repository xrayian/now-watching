<img src=".github/icon.png" width="96" alt="now Watching icon">

# now Watching

A home for everything you watch. Keep track of the movies, series and anime you've seen, right down to the episode and the minute you stopped, and get suggestions that actually fit your taste.

## What it does

- **Pick up where you left off:** mark single episodes, whole seasons, or everything up to a point, and save the exact minute you paused.
- **See the full story:** every show, film, season and episode comes with its synopsis, runtime and cast.
- **Franchises in one place:** cinematic universes and long-running series are grouped together, so you can tick off what you've seen in one go and spot what you missed.
- **Picks made for you:** a For You page built from what you liked, finished and planned, with a reason for every suggestion.
- **Your library, your way:** Watching, Planned, Watched and Dropped lists, plus a look back at what you've watched by genre.
- **Upcoming seasons:** new seasons and episodes show their air dates until they're out.
- **Scores at a glance:** MyAnimeList scores for anime, and IMDb and Rotten Tomatoes scores for films and shows.
- **Bring your history:** import from MyAnimeList, AniList, Letterboxd or IMDb, review every match, and undo it in one tap.
- **Stay up to date:** the app tells you when a new version is out.
- **Your account everywhere:** sign in with Google, Apple or email and your library follows you to any device.

## Get the app

Android builds are on the [Releases](../../releases) page. Download the latest APK and open it on your phone to install. The iOS version builds from the same code and isn't published yet.

## Built with

now Watching is a Flutter app for Android and iOS. Accounts and libraries live in Firebase, and movie and show data comes from TMDB.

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

## Contributing

Want to build it yourself or send a change? [SETUP.md](SETUP.md) covers configuration, building and releases, and [AGENTS.md](AGENTS.md) has the branch and code rules.

## Credits

- [Lucide](https://lucide.dev) icons, ISC licence. Some icons come from [Feather](https://feathericons.com), MIT licence.
- [Font Awesome Free](https://fontawesome.com) brand icons, CC BY 4.0. Font Awesome fonts are under the SIL OFL 1.1 and its code under the MIT licence.
- This product uses the TMDB API but is not endorsed or certified by TMDB.

Full notices are in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and on the app's Open source licences screen.

## Licence

now Watching is released under the [MIT licence](LICENSE).
