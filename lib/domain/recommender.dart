import 'franchise.dart';
import 'media_title.dart';
import 'progress.dart';
import 'title_progress.dart';

class Pick {
  const Pick({required this.title, required this.reason, this.seed});

  final MediaTitle title;
  final String reason;
  final MediaTitle? seed;
}

class Recommender {
  const Recommender({
    required this.titles,
    required this.franchises,
    required this.library,
    this.dismissed = const {},
  });

  final Map<String, MediaTitle> titles;
  final List<Franchise> franchises;
  final Map<String, TitleProgress> library;
  final Set<String> dismissed;

  bool watched(String id) => titles[id]?.isWatched(library[id]) ?? false;

  bool _eligible(String id) {
    final t = titles[id];
    return t != null && canSuggest(t);
  }

  bool canSuggest(MediaTitle t) {
    final p = library[t.id];
    if (t.isWatched(p) || t.isStarted(p)) return false;
    if (p?.dropped ?? false) return false;
    return !dismissed.contains(t.id);
  }

  List<Pick> picks({int limit = 30}) {
    final out = <Pick>[];
    final seen = <String>{};

    void add(String id, String reason, {MediaTitle? seed}) {
      if (seen.contains(id) || !_eligible(id)) return;
      seen.add(id);
      out.add(Pick(title: titles[id]!, reason: reason, seed: seed));
    }

    for (final f in franchises) {
      final watchedIdx = [
        for (var i = 0; i < f.items.length; i++)
          if (watched(f.items[i])) i,
      ];
      if (watchedIdx.isEmpty) continue;
      final last = watchedIdx.last;
      for (var i = 0; i < f.items.length; i++) {
        final id = f.items[i];
        if (watched(id)) continue;
        add(
          id,
          i < last ? 'You skipped this in ${f.name}' : 'Next in ${f.name}',
        );
        if (i > last) break;
      }
    }

    final history = library.values.where((p) {
      final t = titles[p.titleId];
      return t != null && (t.isStarted(p) || p.rating > 0) && p.rating >= 0;
    }).toList()
      ..sort(
        (a, b) => (b.updatedAt ?? DateTime(0)).compareTo(a.updatedAt ?? DateTime(0)),
      );
    for (final p in history) {
      final source = titles[p.titleId]!;
      for (final id in source.similar) {
        add(id, 'Because you watched ${source.label}', seed: source);
      }
    }

    return out.take(limit).toList();
  }

  List<String> similarTo(MediaTitle title) =>
      title.similar.where((id) => titles.containsKey(id)).toList();

  Franchise? franchiseOf(String titleId) {
    for (final f in franchises) {
      if (f.items.contains(titleId)) return f;
    }
    return null;
  }
}
