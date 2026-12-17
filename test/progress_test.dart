import 'package:flutter_test/flutter_test.dart';
import 'package:my_watch_history/domain/media_title.dart';
import 'package:my_watch_history/domain/progress.dart';
import 'package:my_watch_history/domain/title_progress.dart';

MediaTitle series() => MediaTitle.fromJson({
  'id': 'tv:1',
  'kind': 'series',
  'name': 'Test Show',
  'year': '2020',
  'overview': '',
  'seasons': [
    {
      'number': 1,
      'name': 'Season 1',
      'episodes': [
        {'number': 1, 'title': 'One', 'runtime': 40},
        {'number': 2, 'title': 'Two', 'runtime': 40},
      ],
    },
    {
      'number': 2,
      'name': 'Season 2',
      'episodes': [
        {'number': 1, 'title': 'Three', 'runtime': 50},
      ],
    },
  ],
});

void main() {
  test('next episode moves across seasons', () {
    final show = series();
    final p = TitleProgress(
      titleId: show.id,
      episodes: {TitleProgress.key(1, 1), TitleProgress.key(1, 2)},
    );
    expect(show.nextEpisode(p)?.code, 'S2 E1');
    expect(show.watchedCount(p), 2);
    expect(show.isInProgress(p), isTrue);
    expect(show.watchedMinutes(p), 80);
  });

  test('a show is watched once every episode is marked', () {
    final show = series();
    final p = TitleProgress(titleId: show.id, episodes: show.allEpisodeKeys());
    expect(show.isWatched(p), isTrue);
    expect(show.nextEpisode(p), isNull);
    expect(show.progressLine(p), 'All caught up');
  });

  test('previous and next step over season boundaries', () {
    final show = series();
    final first = show.episodeAt(2, 1)!;
    expect(show.previousOf(first)?.code, 'S1 E2');
    expect(show.nextOf(show.episodeAt(1, 2)!)?.code, 'S2 E1');
    expect(show.nextOf(first), isNull);
  });

  test('clock and runtime formatting', () {
    expect(formatRuntime(130), '2h 10m');
    expect(formatClock(75), '1:15');
  });
}
