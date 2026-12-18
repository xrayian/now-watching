import 'package:flutter_test/flutter_test.dart';
import 'package:my_watch_history/data/importers/file_importers.dart';
import 'package:my_watch_history/domain/import_entry.dart';
import 'package:my_watch_history/domain/media_title.dart';
import 'package:my_watch_history/domain/title_progress.dart';
import 'package:my_watch_history/domain/user_settings.dart';

void main() {
  test('parses quoted csv fields', () {
    final rows = parseCsv('a,b\n"x, y","say ""hi"""\r\n');
    expect(rows, [
      ['a', 'b'],
      ['x, y', 'say "hi"'],
    ]);
  });

  test('reads an IMDb ratings export', () {
    const csv =
        'Const,Your Rating,Date Rated,Title,Original Title,URL,Title Type,IMDb Rating,Runtime (mins),Year\n'
        'tt0111161,9,2024-01-01,The Shawshank Redemption,The Shawshank Redemption,https://x,Movie,9.3,142,1994\n'
        'tt0903747,10,2024-01-01,Breaking Bad,Breaking Bad,https://x,TV Series,9.5,49,2008\n'
        'tt0959621,8,2024-01-01,Pilot,Pilot,https://x,TV Episode,9.0,58,2008\n';
    final entries = imdbEntries(csv);
    expect(entries.length, 2);
    expect(entries.first.imdbId, 'tt0111161');
    expect(entries.first.series, isFalse);
    expect(entries.first.liking, 1);
    expect(entries.last.series, isTrue);
    expect(entries.last.status, ImportStatus.watched);
  });

  test('reads a Letterboxd watchlist', () {
    const csv = 'Date,Name,Year,Letterboxd URI\n2024-01-01,Past Lives,2023,https://boxd.it/x\n';
    final entries = letterboxdEntries(csv, fileName: 'watchlist.csv');
    expect(entries.single.name, 'Past Lives');
    expect(entries.single.status, ImportStatus.planned);
  });

  test('reads a MyAnimeList export', () {
    const xml = '<myanimelist><anime><series_title><![CDATA[Frieren: Beyond Journey&#039;s End]]></series_title>'
        '<series_type>TV</series_type><my_watched_episodes>12</my_watched_episodes>'
        '<my_score>9</my_score><my_status>Watching</my_status></anime></myanimelist>';
    final entry = malExportEntries(xml).single;
    expect(entry.name, "Frieren: Beyond Journey's End");
    expect(entry.status, ImportStatus.watching);
    expect(entry.progress, 12);
    expect(entry.anime, isTrue);
  });

  test('finds the season in an anime name', () {
    expect(ImportEntry.seasonFromName('Attack on Titan Season 3'), 3);
    expect(ImportEntry.seasonFromName('Mob Psycho 100 II'), isNull);
    expect(ImportEntry.seasonFromName('Kaguya-sama: Love is War 2nd Season'), 2);
    expect(ImportEntry.baseName('Attack on Titan Season 3 Part 2'), 'Attack on Titan');
  });

  test('imports anime progress into the matching season and keeps more', () {
    final title = MediaTitle(
      id: 'tv:1',
      kind: MediaKind.series,
      name: 'Show',
      year: '2020',
      overview: '',
      palette: MediaTitle.fallbackPalette,
      anime: true,
      seasons: [
        for (final n in [1, 2])
          Season(
            number: n,
            name: 'Season $n',
            airDate: DateTime(2018 + n * 2),
            episodes: [
              for (var e = 1; e <= 3; e++)
                Episode(number: e, title: 'E$e', runtime: 24, overview: '', airDate: DateTime(2018 + n * 2)),
            ],
          ),
      ],
    );
    const entry = ImportEntry(
      name: 'Show Season 2',
      status: ImportStatus.watching,
      anime: true,
      series: true,
      progress: 2,
    );
    final before = TitleProgress(titleId: 'tv:1', episodes: {TitleProgress.key(1, 1), TitleProgress.key(2, 3)});
    final plan = planImport(entry: entry, title: title, before: before, rule: SyncRule.furthest);
    expect(plan.change, ImportChange.updated);
    expect(plan.after.episodes, {'1:1', '2:1', '2:2', '2:3'});
    final kept = planImport(entry: entry, title: title, before: before, rule: SyncRule.appWins);
    expect(kept.change, ImportChange.kept);
    expect(kept.include, isFalse);
  });
}
