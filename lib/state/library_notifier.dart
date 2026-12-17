import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/stores/library_store.dart';
import '../domain/media_title.dart';
import '../domain/progress.dart';
import '../domain/title_progress.dart';
import 'core_providers.dart';

class LibraryState {
  const LibraryState({
    this.entries = const {},
    this.loaded = false,
    this.undo,
    this.undoToken = 0,
  });

  final Map<String, TitleProgress> entries;
  final bool loaded;
  final Map<String, TitleProgress?>? undo;
  final int undoToken;

  TitleProgress? operator [](String id) => entries[id];

  bool get canUndo => undo != null;

  LibraryState copyWith({
    Map<String, TitleProgress>? entries,
    bool? loaded,
    Map<String, TitleProgress?>? undo,
    bool clearUndo = false,
  }) => LibraryState(
    entries: entries ?? this.entries,
    loaded: loaded ?? this.loaded,
    undo: clearUndo ? null : (undo ?? this.undo),
    undoToken: undo != null ? undoToken + 1 : undoToken,
  );
}

final libraryProvider = NotifierProvider<LibraryNotifier, LibraryState>(
  LibraryNotifier.new,
);

class LibraryNotifier extends Notifier<LibraryState> {
  LibraryStore? _store;
  final _pending = <Future<void>>{};

  @override
  LibraryState build() {
    _store = ref.watch(libraryStoreProvider);
    final store = _store;
    if (store == null) return const LibraryState(loaded: true);
    final sub = store.watchLibrary().listen(
      (entries) => state = state.copyWith(entries: entries, loaded: true),
    );
    ref.onDispose(sub.cancel);
    return const LibraryState();
  }

  TitleProgress _of(String id) => state.entries[id] ?? TitleProgress(titleId: id);

  void _apply(List<TitleProgress> changes, {bool undoable = true}) {
    final store = _store;
    if (store == null || changes.isEmpty) return;
    final before = {for (final c in changes) c.titleId: state.entries[c.titleId]};
    final next = {...state.entries};
    for (final c in changes) {
      if (c.isEmpty) {
        next.remove(c.titleId);
      } else {
        next[c.titleId] = c;
      }
    }
    state = state.copyWith(
      entries: next,
      undo: undoable ? before : null,
      clearUndo: !undoable,
    );
    for (final c in changes) {
      _track(c.isEmpty ? store.remove(c.titleId) : store.put(c));
    }
  }

  void _track(Future<void> write) {
    _pending.add(write);
    unawaited(write.whenComplete(() => _pending.remove(write)));
  }

  Future<void> flush() => Future.wait(_pending.toList());

  int get undoToken => state.undoToken;

  void undo({int? token}) {
    final snapshot = state.undo;
    final store = _store;
    if (snapshot == null || store == null) return;
    if (token != null && token != state.undoToken) return;
    final next = {...state.entries};
    for (final e in snapshot.entries) {
      final previous = e.value;
      if (previous == null) {
        next.remove(e.key);
        _track(store.remove(e.key));
      } else {
        next[e.key] = previous;
        _track(store.put(previous));
      }
    }
    state = state.copyWith(entries: next, clearUndo: true);
  }

  int gapsBefore(MediaTitle title, int season, int episode) {
    final p = state.entries[title.id];
    return title
        .episodesBefore(season, episode)
        .where((r) => !(p?.hasEpisode(r.season.number, r.episode.number) ?? false))
        .length;
  }

  void setEpisodes(
    MediaTitle title,
    int season,
    Iterable<int> episodes,
    bool watched,
  ) {
    final p = _of(title.id);
    final keys = {for (final e in episodes) TitleProgress.key(season, e)};
    final next = watched ? {...p.episodes, ...keys} : ({...p.episodes}..removeAll(keys));
    final r = p.resume;
    final clear = watched &&
        r != null &&
        r.season == season &&
        episodes.contains(r.episode);
    _apply([p.copyWith(episodes: next, clearResume: clear)]);
  }

  void markEpisodesUpTo(MediaTitle title, int season, int episode) {
    final p = _of(title.id);
    final keys = {
      for (final r in title.episodesBefore(season, episode))
        TitleProgress.key(r.season.number, r.episode.number),
      TitleProgress.key(season, episode),
    };
    final rp = p.resume;
    final clear = rp != null &&
        rp.season != null &&
        rp.episode != null &&
        keys.contains(TitleProgress.key(rp.season!, rp.episode!));
    _apply([p.copyWith(episodes: {...p.episodes, ...keys}, clearResume: clear)]);
  }

  EpisodeRef? markNext(MediaTitle title) {
    final next = title.nextEpisode(state.entries[title.id]);
    if (next == null) return null;
    setEpisodes(title, next.season.number, [next.episode.number], true);
    return next;
  }

  void setSeason(MediaTitle title, int season, bool watched) {
    final s = title.seasons.firstWhere((x) => x.number == season);
    setEpisodes(title, season, [for (final e in s.episodes) e.number], watched);
  }

  void setMovieWatched(MediaTitle title, bool watched) {
    final p = _of(title.id);
    _apply([p.copyWith(movieWatched: watched, clearResume: watched)]);
  }

  void setWatched(MediaTitle title, bool watched) {
    if (title.isMovie) return setMovieWatched(title, watched);
    final p = _of(title.id);
    _apply([
      p.copyWith(
        episodes: watched ? title.allEpisodeKeys() : const {},
        clearResume: true,
      ),
    ]);
  }

  void markAllWatched(Iterable<MediaTitle> titles) {
    _apply([
      for (final t in titles)
        t.isMovie
            ? _of(t.id).copyWith(movieWatched: true, clearResume: true)
            : _of(t.id).copyWith(episodes: t.allEpisodeKeys(), clearResume: true),
    ]);
  }

  void saveResume(MediaTitle title, ResumePoint point) {
    _apply([_of(title.id).copyWith(resume: point)]);
  }

  bool toggleSaved(String id) {
    final p = _of(id);
    _apply([p.copyWith(saved: !p.saved)], undoable: false);
    return !p.saved;
  }

  void setDropped(String id, bool dropped) {
    _apply([_of(id).copyWith(dropped: dropped)]);
  }

  void setRating(String id, int rating) {
    _apply([_of(id).copyWith(rating: rating)], undoable: false);
  }

  int cycleRating(String id) {
    final p = _of(id);
    final next = switch (p.rating) {
      0 => 1,
      1 => -1,
      _ => 0,
    };
    _apply([p.copyWith(rating: next)], undoable: false);
    return next;
  }
}
