import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/env.dart';
import '../data/importers/account_importers.dart';
import '../data/importers/file_importers.dart';
import '../data/importers/title_matcher.dart';
import '../domain/import_entry.dart';
import '../domain/user_settings.dart';
import 'core_providers.dart';
import 'library_notifier.dart';
import 'settings_notifier.dart';

enum ImportPhase { idle, fetching, matching, review, done, failed }

class ImportState {
  const ImportState({
    this.phase = ImportPhase.idle,
    this.source,
    this.total = 0,
    this.checked = 0,
    this.matches = const [],
    this.missing = const [],
    this.applied = 0,
    this.message,
  });

  final ImportPhase phase;
  final ImportSource? source;
  final int total;
  final int checked;
  final List<ImportMatch> matches;
  final List<ImportEntry> missing;
  final int applied;
  final String? message;

  bool get busy => phase == ImportPhase.fetching || phase == ImportPhase.matching;

  Iterable<ImportMatch> of(ImportChange change) => matches.where((m) => m.change == change);

  int get selected => matches.where((m) => m.include).length;

  ImportState copyWith({
    ImportPhase? phase,
    int? total,
    int? checked,
    List<ImportMatch>? matches,
    List<ImportEntry>? missing,
    int? applied,
    String? message,
  }) => ImportState(
    phase: phase ?? this.phase,
    source: source,
    total: total ?? this.total,
    checked: checked ?? this.checked,
    matches: matches ?? this.matches,
    missing: missing ?? this.missing,
    applied: applied ?? this.applied,
    message: message ?? this.message,
  );
}

final accountImportersProvider = Provider<AccountImporters>(
  (ref) => AccountImporters(malClientId: Env.malClientId, traktClientId: Env.traktClientId),
);

final importProvider = NotifierProvider<ImportNotifier, ImportState>(ImportNotifier.new);

class ImportNotifier extends Notifier<ImportState> {
  int _run = 0;

  @override
  ImportState build() => const ImportState();

  void reset() {
    _run++;
    state = const ImportState();
  }

  Future<void> fromAccount(ImportSource source, String username) {
    final importers = ref.read(accountImportersProvider);
    return _start(source, () => switch (source) {
      ImportSource.aniList => importers.aniList(username),
      ImportSource.myAnimeList => importers.myAnimeList(username),
      ImportSource.trakt => importers.trakt(username),
      _ => throw const ImportException('This service imports from a file.'),
    });
  }

  Future<void> fromFile(ImportSource source, String fileName, List<int> bytes) =>
      _start(source, () async {
        final text = decodeText(bytes);
        return switch (source) {
          ImportSource.imdb => imdbEntries(text),
          ImportSource.letterboxd => letterboxdEntries(text, fileName: fileName),
          ImportSource.myAnimeList => malExportEntries(text),
          _ => throw const ImportException('This service imports from your account.'),
        };
      });

  Future<void> _start(ImportSource source, Future<List<ImportEntry>> Function() load) async {
    final run = ++_run;
    state = ImportState(phase: ImportPhase.fetching, source: source);
    final List<ImportEntry> entries;
    try {
      entries = await load();
    } on ImportException catch (e) {
      if (run == _run) state = state.copyWith(phase: ImportPhase.failed, message: e.message);
      return;
    } on Exception {
      if (run == _run) {
        state = state.copyWith(
          phase: ImportPhase.failed,
          message: 'Something went wrong reading your ${source.label} list.',
        );
      }
      return;
    }
    if (run != _run) return;
    if (entries.isEmpty) {
      state = state.copyWith(phase: ImportPhase.failed, message: 'Your ${source.label} list is empty.');
      return;
    }
    state = state.copyWith(phase: ImportPhase.matching, total: entries.length, checked: 0);
    final matcher = TitleMatcher(ref.read(catalogRepositoryProvider));
    final rule = ref.read(settingsProvider).syncRule;
    final matches = <String, ImportMatch>{};
    final missing = <ImportEntry>[];
    const batch = 4;
    for (var i = 0; i < entries.length; i += batch) {
      final slice = entries.skip(i).take(batch).toList();
      final found = await Future.wait([
        for (final e in slice) matcher.match(e).catchError((Object _) => null),
      ]);
      if (run != _run) return;
      final library = ref.read(libraryProvider).entries;
      for (var j = 0; j < slice.length; j++) {
        final title = found[j];
        if (title == null) {
          missing.add(slice[j]);
          continue;
        }
        final previous = matches[title.id];
        final plan = planImport(
          entry: slice[j],
          title: title,
          before: library[title.id],
          current: previous?.after,
          rule: rule,
        );
        matches[title.id] = previous == null ? plan : _combine(previous, plan);
      }
      state = state.copyWith(checked: (i + slice.length).clamp(0, entries.length));
    }
    final list = matches.values.toList();
    state = state.copyWith(
      phase: ImportPhase.review,
      matches: [
        for (final m in list)
          rule == SyncRule.ask && m.isConflict ? m.withInclude(false) : m,
      ],
      missing: missing,
    );
  }

  ImportMatch _combine(ImportMatch previous, ImportMatch next) => ImportMatch(
    entry: previous.entry,
    title: next.title,
    before: previous.before,
    after: next.after,
    change: next.change,
    include: next.include,
  );

  void toggle(String titleId, bool include) {
    state = state.copyWith(
      matches: [
        for (final m in state.matches) m.title.id == titleId ? m.withInclude(include) : m,
      ],
    );
  }

  void apply() {
    final chosen = [for (final m in state.matches) if (m.include) m.after];
    ref.read(libraryProvider.notifier).importProgress(chosen);
    state = state.copyWith(phase: ImportPhase.done, applied: chosen.length);
  }
}
