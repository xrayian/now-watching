import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../app/theme.dart';
import '../../domain/franchise.dart';
import '../../domain/media_title.dart';
import '../../domain/progress.dart';
import '../../state/catalog_providers.dart';
import '../../state/library_notifier.dart';
import '../../widgets/back_button.dart';
import '../../widgets/choice_chips.dart';
import '../../widgets/feedback.dart';
import '../../widgets/poster_art.dart';
import '../../widgets/poster_card.dart';
import '../../widgets/progress_line.dart';
import '../../widgets/states.dart';
import '../../widgets/title_row.dart';

enum FranchiseOrder { release, story }

final franchiseOrderProvider =
    NotifierProvider.autoDispose.family<FranchiseOrderNotifier, FranchiseOrder, String>(
      FranchiseOrderNotifier.new,
    );

class FranchiseOrderNotifier extends Notifier<FranchiseOrder> {
  FranchiseOrderNotifier(this.id);

  final String id;

  @override
  FranchiseOrder build() => FranchiseOrder.release;

  void select(FranchiseOrder order) => state = order;
}

class FranchiseScreen extends ConsumerWidget {
  const FranchiseScreen({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final franchise = ref.watch(franchiseProvider(id));
    final titles = ref.watch(knownTitlesProvider);
    return Scaffold(
      body: AsyncView(
        value: franchise,
        onRetry: () => ref.invalidate(franchiseProvider(id)),
        builder: (f) {
          if (f == null) {
            return const SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppBackButton(),
                  Expanded(
                    child: MessageState(
                      icon: LucideIcons.layers,
                      title: 'Franchise not found',
                      body: 'It may have been removed from the catalogue.',
                    ),
                  ),
                ],
              ),
            );
          }
          return AsyncView(
            value: titles,
            onRetry: () => ref.invalidate(knownTitlesProvider),
            builder: (all) => _FranchiseBody(franchise: f, titles: all),
          );
        },
      ),
    );
  }
}

class _FranchiseBody extends ConsumerWidget {
  const _FranchiseBody({required this.franchise, required this.titles});

  final Franchise franchise;
  final Map<String, MediaTitle> titles;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref.watch(franchiseOrderProvider(franchise.id));
    final library = ref.watch(libraryProvider.select((s) => s.entries));
    final text = Theme.of(context).textTheme;
    final items = [for (final id in franchise.items) ?titles[id]];
    final watched = items.where((t) => t.isWatched(library[t.id])).length;
    final top = MediaQuery.paddingOf(context).top;

    final groups = <(String?, List<MediaTitle>)>[];
    if (order == FranchiseOrder.story && franchise.hasStoryOrder) {
      groups.add((null, [for (final id in franchise.storyOrder) ?titles[id]]));
    } else if (franchise.phases.isNotEmpty) {
      for (final phase in franchise.phases) {
        groups.add((phase.name, [for (final id in franchise.phaseItems(phase)) ?titles[id]]));
      }
    } else {
      groups.add((null, items));
    }

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: SizedBox(
            height: 220 + top,
            child: Stack(
              fit: StackFit.expand,
              children: [
                GradientArt(colors: franchise.palette),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00000000), Palette.black],
                      stops: [0.3, 1],
                    ),
                  ),
                ),
                Positioned(top: top + 4, left: 4, child: const AppBackButton()),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 12,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(franchise.name, style: AppTheme.display(30)),
                      if (franchise.subtitle.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(franchise.subtitle, style: text.bodySmall?.copyWith(color: Palette.textSoft)),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          sliver: SliverList.list(
            children: [
              Text('$watched of ${items.length} watched', style: text.titleSmall),
              const SizedBox(height: 8),
              ProgressLine(value: items.isEmpty ? 0 : watched / items.length),
              const SizedBox(height: 16),
              if (watched < items.length)
                FilledButton.icon(
                  onPressed: () {
                    ref.read(libraryProvider.notifier).markAllWatched(items);
                    showUndoable(context, ref, 'Marked all of ${franchise.name} as watched');
                  },
                  icon: const Icon(LucideIcons.listChecks, size: 18),
                  label: const Text('Mark all watched'),
                )
              else
                Row(
                  children: [
                    const Icon(LucideIcons.circleCheck, color: Palette.success),
                    const SizedBox(width: 8),
                    Text('All watched', style: text.titleSmall),
                  ],
                ),
            ],
          ),
        ),
        if (franchise.hasStoryOrder)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: ChoiceRow<FranchiseOrder>(
                options: const [
                  (FranchiseOrder.release, 'Release order'),
                  (FranchiseOrder.story, 'Story order'),
                ],
                selected: order,
                onSelected: ref.read(franchiseOrderProvider(franchise.id).notifier).select,
              ),
            ),
          ),
        for (final (name, list) in groups) ...[
          if (name != null) SliverToBoxAdapter(child: SectionHeading(name)),
          if (name == null) const SliverToBoxAdapter(child: SizedBox(height: 8)),
          SliverList.builder(
            itemCount: list.length,
            itemBuilder: (_, i) => TitleRow(title: list[i]),
          ),
        ],
        SliverToBoxAdapter(child: SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom)),
      ],
    );
  }
}
