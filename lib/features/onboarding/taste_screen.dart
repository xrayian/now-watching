import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../app/theme.dart';
import '../../domain/media_title.dart';
import '../../state/catalog_providers.dart';
import '../../state/library_notifier.dart';
import '../../state/settings_notifier.dart';
import '../../widgets/feedback.dart';
import '../../widgets/poster_art.dart';
import '../../widgets/poster_card.dart';
import '../../widgets/states.dart';

final tasteSelectionProvider =
    NotifierProvider.autoDispose<TasteSelection, Set<String>>(TasteSelection.new);

class TasteSelection extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void toggle(String id) => state = state.contains(id)
      ? ({...state}..remove(id))
      : {...state, id};
}

class TasteScreen extends ConsumerWidget {
  const TasteScreen({super.key});

  void _finish(WidgetRef ref, List<MediaTitle> picked) {
    if (picked.isNotEmpty) {
      ref.read(libraryProvider.notifier).markAllWatched(picked);
    }
    ref.read(settingsProvider.notifier).completeTaste();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(bundledCatalogProvider);
    final selected = ref.watch(tasteSelectionProvider);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text('Step 2 of 2', style: text.labelLarge?.copyWith(color: Palette.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => _finish(ref, const []),
            child: const Text('Skip'),
          ),
        ],
      ),
      body: AsyncView(
        value: catalog,
        onRetry: () => ref.invalidate(bundledCatalogProvider),
        builder: (data) {
          final titles = data.titles.values.toList();
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                sliver: SliverList.list(
                  children: [
                    Text('What have you already watched?', style: AppTheme.display(26)),
                    const SizedBox(height: 8),
                    Text(
                      'Tap everything you’ve finished. Your first picks come from these.',
                      style: text.bodyMedium?.copyWith(color: Palette.textSecondary),
                    ),
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverGrid.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 2 / 3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemCount: titles.length,
                  itemBuilder: (_, i) {
                    final t = titles[i];
                    final on = selected.contains(t.id);
                    return Semantics(
                      button: true,
                      selected: on,
                      label: t.label,
                      excludeSemantics: true,
                      child: GestureDetector(
                        onTap: () => ref.read(tasteSelectionProvider.notifier).toggle(t.id),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: on ? Palette.accent : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              PosterArt(title: t),
                              if (on) const Positioned(top: 6, right: 6, child: WatchedBadge()),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 120)),
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => showNote(
                    context,
                    'Importing from other apps is coming in a later update.',
                  ),
                  icon: const Icon(LucideIcons.import, size: 18),
                  label: const Text('Import instead'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    final all = catalog.value?.titles ?? const <String, MediaTitle>{};
                    _finish(ref, [
                      for (final id in selected)
                        if (all[id] case final t?) t,
                    ]);
                  },
                  child: Text(selected.isEmpty ? 'Continue' : 'Continue (${selected.length})'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
