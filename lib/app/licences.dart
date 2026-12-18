import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

void registerLicences() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
      const ['Lucide icons'],
      await rootBundle.loadString('assets/licenses/lucide.txt'),
    );
    yield LicenseEntryWithLineBreaks(
      const ['Font Awesome Free'],
      await rootBundle.loadString('assets/licenses/font_awesome.txt'),
    );
    yield LicenseEntryWithLineBreaks(
      const ['Fluent Emoji'],
      await rootBundle.loadString('assets/licenses/fluent_emoji.txt'),
    );
    yield const LicenseEntryWithLineBreaks(
      ['TMDB'],
      'This product uses the TMDB API but is not endorsed or certified by TMDB.',
    );
    yield const LicenseEntryWithLineBreaks(
      ['MyAnimeList', 'Jikan'],
      'Anime scores from MyAnimeList, through its API or Jikan.',
    );
    yield const LicenseEntryWithLineBreaks(
      ['AniList'],
      'Anime scores from AniList.',
    );
    yield const LicenseEntryWithLineBreaks(
      ['OMDb'],
      'IMDb, Rotten Tomatoes and Metacritic scores via OMDb.',
    );
    yield const LicenseEntryWithLineBreaks(
      ['Simple Icons'],
      'Brand icons from Simple Icons, released under CC0 1.0. Each logo is a trademark of its owner.',
    );
  });
}
