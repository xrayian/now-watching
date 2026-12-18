import 'media_title.dart';
import 'title_progress.dart';

class EpisodeRef {
  const EpisodeRef(this.season, this.episode);

  final Season season;
  final Episode episode;

  String get code => 'S${season.number} E${episode.number}';
}

extension TitleProgressMath on MediaTitle {
  int watchedCount(TitleProgress? p) {
    if (p == null) return 0;
    var count = 0;
    for (final s in seasons) {
      for (final e in s.released) {
        if (p.hasEpisode(s.number, e.number)) count++;
      }
    }
    return count;
  }

  bool isWatched(TitleProgress? p) {
    if (p == null) return false;
    if (isMovie) return p.movieWatched;
    return episodeCount > 0 && watchedCount(p) == episodeCount;
  }

  bool isStarted(TitleProgress? p) {
    if (p == null) return false;
    if (isMovie) return p.movieWatched || p.resume != null;
    return p.episodes.isNotEmpty || p.resume != null;
  }

  bool isInProgress(TitleProgress? p) =>
      isStarted(p) && !isWatched(p) && !(p?.dropped ?? false);

  List<EpisodeRef> get allEpisodes => [
    for (final s in seasons)
      for (final e in s.released) EpisodeRef(s, e),
  ];

  List<EpisodeRef> episodesBefore(int season, int episode) => [
    for (final r in allEpisodes)
      if (r.season.number < season ||
          (r.season.number == season && r.episode.number < episode))
        r,
  ];

  EpisodeRef? nextEpisode(TitleProgress? p) {
    final all = allEpisodes;
    if (all.isEmpty) return null;
    if (p == null) return all.first;
    var last = -1;
    for (var i = 0; i < all.length; i++) {
      if (p.hasEpisode(all[i].season.number, all[i].episode.number)) last = i;
    }
    final r = p.resume;
    if (r != null && r.season != null && r.episode != null) {
      for (var i = 0; i < all.length; i++) {
        if (r.isAt(all[i].season.number, all[i].episode.number) &&
            !p.hasEpisode(all[i].season.number, all[i].episode.number) &&
            i > last) {
          return all[i];
        }
      }
    }
    for (var i = last + 1; i < all.length; i++) {
      if (!p.hasEpisode(all[i].season.number, all[i].episode.number)) {
        return all[i];
      }
    }
    return null;
  }

  int skippedCount(TitleProgress? p) {
    if (p == null) return 0;
    final next = nextEpisode(p);
    final all = allEpisodes;
    var count = 0;
    for (final r in all) {
      if (next != null && identical(r.episode, next.episode)) break;
      if (!p.hasEpisode(r.season.number, r.episode.number)) count++;
    }
    return count;
  }

  EpisodeRef? episodeAt(int season, int episode) {
    for (final s in seasons) {
      if (s.number != season) continue;
      for (final e in s.episodes) {
        if (e.number == episode) return EpisodeRef(s, e);
      }
    }
    return null;
  }

  EpisodeRef? previousOf(EpisodeRef ref) {
    final si = seasons.indexOf(ref.season);
    final ei = ref.season.episodes.indexOf(ref.episode);
    if (ei > 0) return EpisodeRef(ref.season, ref.season.episodes[ei - 1]);
    if (si > 0 && seasons[si - 1].episodes.isNotEmpty) {
      final prev = seasons[si - 1];
      return EpisodeRef(prev, prev.episodes.last);
    }
    return null;
  }

  EpisodeRef? nextOf(EpisodeRef ref) {
    final si = seasons.indexOf(ref.season);
    final ei = ref.season.episodes.indexOf(ref.episode);
    if (ei < ref.season.episodes.length - 1) {
      return EpisodeRef(ref.season, ref.season.episodes[ei + 1]);
    }
    if (si < seasons.length - 1 && seasons[si + 1].isOut) {
      final next = seasons[si + 1];
      return EpisodeRef(next, next.episodes.first);
    }
    return null;
  }

  double progressFraction(TitleProgress? p) {
    if (isMovie) {
      if (p?.movieWatched ?? false) return 1;
      final r = p?.resume;
      final total = (runtime ?? 0) * 60;
      if (r == null || total == 0) return 0;
      return (r.seconds / total).clamp(0, 1).toDouble();
    }
    final count = episodeCount;
    if (count == 0) return 0;
    return (watchedCount(p) / count).clamp(0, 1).toDouble();
  }

  String leftLine(TitleProgress? p) {
    final left = episodeCount - watchedCount(p);
    return left == 1 ? '1 episode left' : '$left episodes left';
  }

  String progressLine(TitleProgress? p) {
    if (isMovie) {
      if (p?.movieWatched ?? false) return 'Watched';
      final r = p?.resume;
      if (r != null) {
        return 'Stopped at ${formatClock(r.seconds)} of ${formatRuntime(runtime ?? 0)}';
      }
      return '$year · ${formatRuntime(runtime ?? 0)}';
    }
    final next = nextEpisode(p);
    if (next == null) {
      final up = upcomingSeason;
      return up == null ? 'All caught up' : 'Caught up · ${upcomingLabel(up)}';
    }
    final r = p?.resume;
    final at = r != null && r.isAt(next.season.number, next.episode.number)
        ? ' · ${formatClock(r.seconds)} in'
        : '';
    return '${next.code} · ${next.episode.title}$at';
  }

  int watchedMinutes(TitleProgress? p) {
    if (p == null) return 0;
    if (isMovie) return p.movieWatched ? (runtime ?? 0) : 0;
    var minutes = 0;
    for (final s in seasons) {
      for (final e in s.episodes) {
        if (p.hasEpisode(s.number, e.number)) minutes += e.runtime;
      }
    }
    return minutes;
  }

  Set<String> allEpisodeKeys() => {
    for (final s in seasons)
      for (final e in s.released) TitleProgress.key(s.number, e.number),
  };
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String formatAirDate(DateTime d, {bool withYear = true}) {
  final now = DateTime.now();
  final year = withYear || d.year != now.year ? ' ${d.year}' : '';
  return '${_months[d.month - 1]} ${d.day}$year';
}

String upcomingLabel(Season s) {
  final next = s.episodes.where((e) => !s.isEpisodeOut(e)).firstOrNull;
  final date = next?.airDate ?? s.airDate;
  final what = s.isAnnounced ? s.displayName : 'Next episode';
  return date == null ? '$what announced' : '$what on ${formatAirDate(date, withYear: false)}';
}
