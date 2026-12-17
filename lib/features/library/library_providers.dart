import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/media_title.dart';
import '../../domain/progress.dart';
import '../../state/catalog_providers.dart';
import '../../state/library_notifier.dart';

enum LibrarySegment { watching, watched, saved, dropped }

extension LibrarySegmentLabel on LibrarySegment {
  String get label => switch (this) {
    LibrarySegment.watching => 'Watching',
    LibrarySegment.watched => 'Watched',
    LibrarySegment.saved => 'My list',
    LibrarySegment.dropped => 'Dropped',
  };
}

final librarySegmentProvider = NotifierProvider<LibrarySegmentNotifier, LibrarySegment>(
  LibrarySegmentNotifier.new,
);

class LibrarySegmentNotifier extends Notifier<LibrarySegment> {
  @override
  LibrarySegment build() => LibrarySegment.watching;

  void select(LibrarySegment value) => state = value;
}

class LibraryView {
  const LibraryView({
    required this.segments,
    required this.titlesWatched,
    required this.episodesWatched,
    required this.hoursWatched,
  });

  final Map<LibrarySegment, List<MediaTitle>> segments;
  final int titlesWatched;
  final int episodesWatched;
  final int hoursWatched;
}

final libraryViewProvider = FutureProvider<LibraryView>((ref) async {
  final titles = await ref.watch(knownTitlesProvider.future);
  final entries = ref.watch(libraryProvider.select((s) => s.entries));
  final sorted = entries.values.toList()
    ..sort((a, b) => (b.updatedAt ?? DateTime(0)).compareTo(a.updatedAt ?? DateTime(0)));
  final segments = {for (final s in LibrarySegment.values) s: <MediaTitle>[]};
  var watchedTitles = 0;
  var episodes = 0;
  var minutes = 0;
  for (final p in sorted) {
    final t = titles[p.titleId];
    if (t == null) continue;
    final watched = t.isWatched(p);
    if (watched) watchedTitles++;
    if (t.isSeries) episodes += t.watchedCount(p);
    minutes += t.watchedMinutes(p);
    if (p.dropped) {
      segments[LibrarySegment.dropped]!.add(t);
    } else if (watched) {
      segments[LibrarySegment.watched]!.add(t);
    } else if (t.isStarted(p)) {
      segments[LibrarySegment.watching]!.add(t);
    }
    if (p.saved && !watched) segments[LibrarySegment.saved]!.add(t);
  }
  return LibraryView(
    segments: segments,
    titlesWatched: watchedTitles,
    episodesWatched: episodes,
    hoursWatched: minutes ~/ 60,
  );
});
