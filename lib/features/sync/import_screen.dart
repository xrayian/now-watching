import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../app/theme.dart';
import '../../domain/import_entry.dart';
import '../../domain/progress.dart';
import '../../state/import_notifier.dart';
import '../../state/library_notifier.dart';
import '../../widgets/back_button.dart';
import '../../widgets/poster_card.dart';
import '../../widgets/states.dart';

class ImportScreen extends ConsumerWidget {
  const ImportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(importProvider);
    final notifier = ref.read(importProvider.notifier);
    final label = state.source?.label ?? 'your list';
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && state.phase != ImportPhase.done) notifier.reset();
      },
      child: Scaffold(
        appBar: AppBar(leading: const AppBackButton()),
        body: switch (state.phase) {
          ImportPhase.idle || ImportPhase.fetching => _Working(
            title: 'Reading $label',
            detail: 'This takes a few seconds.',
          ),
          ImportPhase.matching => _Working(
            title: 'Matching your titles',
            detail: '${state.checked} of ${state.total} checked',
            value: state.total == 0 ? null : state.checked / state.total,
          ),
          ImportPhase.failed => Center(
            child: MessageState(
              icon: LucideIcons.circleAlert,
              title: 'Couldn’t import from $label',
              body: state.message ?? 'Something went wrong.',
              actionLabel: 'Back',
              onAction: () => Navigator.of(context).maybePop(),
            ),
          ),
          ImportPhase.review => _Review(state: state),
          ImportPhase.done => Center(
            child: MessageState(
              icon: LucideIcons.circleCheck,
              title: 'Imported ${state.applied} ${state.applied == 1 ? 'title' : 'titles'}',
              body: 'They’re in your library now. You can undo this if it doesn’t look right.',
              actionLabel: 'Undo import',
              onAction: () {
                ref.read(libraryProvider.notifier).undo();
                notifier.reset();
                Navigator.of(context).maybePop();
              },
            ),
          ),
        },
      ),
    );
  }
}

class _Working extends StatelessWidget {
  const _Working({required this.title, required this.detail, this.value});

  final String title;
  final String detail;
  final double? value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: AppTheme.display(24), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 6,
              color: Palette.accent,
              backgroundColor: Palette.surfaceHigh,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            detail,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Palette.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _Review extends ConsumerWidget {
  const _Review({required this.state});

  final ImportState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(importProvider.notifier);
    final text = Theme.of(context).textTheme;
    final added = state.of(ImportChange.added).toList();
    final updated = state.of(ImportChange.updated).toList();
    final unchanged = state.of(ImportChange.unchanged).length;
    final kept = state.of(ImportChange.kept).length;
    final count = state.selected;
    return Column(
      children: [
        Expanded(
          child: ListView(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ready to import', style: AppTheme.display(28)),
                    const SizedBox(height: 8),
                    Text(
                      'Found ${state.total} on ${state.source?.label}. Check what changes, then import.',
                      style: text.bodyMedium?.copyWith(color: Palette.textSecondary),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _Count(value: added.length, label: 'New'),
                    _Count(value: updated.length, label: 'Updated'),
                    _Count(value: unchanged + kept, label: 'No change'),
                    _Count(value: state.missing.length, label: 'Not found'),
                  ],
                ),
              ),
              if (updated.isNotEmpty) ...[
                const SectionHeading('Already in your library'),
                for (final m in updated)
                  CheckboxListTile(
                    value: m.include,
                    onChanged: (v) => notifier.toggle(m.title.id, v ?? false),
                    title: Text(m.title.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(describeImport(m)),
                  ),
              ],
              if (added.isNotEmpty) ...[
                const SectionHeading('New to your library'),
                for (final m in added)
                  CheckboxListTile(
                    value: m.include,
                    onChanged: (v) => notifier.toggle(m.title.id, v ?? false),
                    title: Text(m.title.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(describeImport(m)),
                  ),
              ],
              if (state.missing.isNotEmpty)
                ExpansionTile(
                  leading: const Icon(LucideIcons.searchX, size: 22),
                  title: Text('${state.missing.length} we couldn’t match'),
                  subtitle: const Text('Search for these yourself to add them'),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final e in state.missing.take(200))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          e.year.isEmpty ? e.name : '${e.name} (${e.year})',
                          style: text.bodyMedium?.copyWith(color: Palette.textSecondary),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: count == 0 ? null : notifier.apply,
              child: Text(count == 0 ? 'Nothing to import' : 'Import $count ${count == 1 ? 'title' : 'titles'}'),
            ),
          ),
        ),
      ],
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text('$value', style: AppTheme.display(24)),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Palette.textMuted),
          ),
        ],
      ),
    );
  }
}

String describeImport(ImportMatch m) {
  final a = m.after;
  final b = m.before;
  final t = m.title;
  String state() => a.dropped
      ? 'Dropped'
      : a.saved
      ? 'Plan to watch'
      : 'In your library';
  if (t.isMovie) return a.movieWatched ? 'Watched' : state();
  final watched = t.watchedCount(a);
  if (watched == 0) return state();
  final total = t.episodeCount;
  final base = total > 0 && watched >= total ? 'Watched' : '$watched of $total episodes';
  final gained = watched - t.watchedCount(b);
  return b == null || gained <= 0 ? base : '$base · $gained new';
}
