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
      'Anime scores from MyAnimeList via Jikan.',
    );
    yield const LicenseEntryWithLineBreaks(
      ['OMDb'],
      'IMDb and Rotten Tomatoes scores via OMDb.',
    );
  });
}
