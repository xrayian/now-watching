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
import '../../widgets/motion.dart';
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
    final titles = ref.watch(franchiseTitlesProvider(id));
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
            onRetry: () => ref.invalidate(franchiseTitlesProvider(id)),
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
            height: (franchise.backdrop == null ? 196 : 260) + top,
            child: Stack(
              fit: StackFit.expand,
              children: [
                GradientArt(colors: franchise.palette),
                if (franchise.backdrop case final url?) NetImage(url: url),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x33000000), Palette.black],
                      stops: [0.2, 1],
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
                      Text(
                        'FRANCHISE',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.44,
                          color: Palette.accentSoft,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(franchise.name, style: AppTheme.display(30)),
                      if (franchise.subtitle.isNotEmpty || franchise.years.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          [
                            if (franchise.subtitle.isNotEmpty) franchise.subtitle,
                            if (franchise.years.isNotEmpty) franchise.years,
                          ].join(' · '),
                          style: text.bodySmall?.copyWith(color: Palette.textSoft),
                        ),
                      ],
                      if (franchise.genres.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          franchise.genres.take(3).join(' · '),
                          style: text.bodySmall?.copyWith(color: Palette.textMuted),
                        ),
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
              SegmentedProgress(
                height: 6,
                done: [for (final t in items) t.isWatched(library[t.id])],
              ),
              const SizedBox(height: 16),
              if (watched < items.length)
                SizedBox(
                  height: 46,
                  child: FilledButton.icon(
                    onPressed: () {
                      ref.read(libraryProvider.notifier).markAllWatched(items);
                      showUndoable(context, ref, 'Marked all of ${franchise.name} as watched');
                    },
                    icon: const Icon(LucideIcons.listChecks),
                    label: const Text('Mark all watched'),
                  ),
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
            itemBuilder: (_, i) => FadeSlideIn(
              key: ValueKey((order, list[i].id)),
              delay: Duration(milliseconds: 25 * i.clamp(0, 8)),
              offset: 8,
              child: TitleRow(
                title: list[i],
                trailing: _RowToggle(title: list[i]),
              ),
            ),
          ),
        ],
        SliverToBoxAdapter(child: SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom)),
      ],
    );
  }
}

class _RowToggle extends ConsumerWidget {
  const _RowToggle({required this.title});

  final MediaTitle title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final watched = ref.watch(libraryProvider.select((s) => title.isWatched(s[title.id])));
    return SizedBox(
      width: 48,
      height: 48,
      child: Tooltip(
        message: watched ? 'Unmark ${title.label}' : 'Mark ${title.label} watched',
        child: Pressable(
          scale: 0.85,
          onTap: () {
            ref.read(libraryProvider.notifier).setWatched(title, !watched);
            showUndoable(
              context,
              ref,
              watched ? 'Unmarked ${title.label}' : 'Marked ${title.label} as watched',
            );
          },
          child: Center(
            child: PopSwitcher(
              child: watched
                  ? Container(
                      key: const ValueKey(true),
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(color: Palette.accent, shape: BoxShape.circle),
                      child: Icon(LucideIcons.check, size: 18, color: Palette.accentInk),
                    )
                  : Container(
                      key: const ValueKey(false),
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Palette.outlineStrong, width: 2),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
