import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../app/theme.dart';
import '../../domain/franchise.dart';
import '../../state/catalog_providers.dart';
import '../../state/franchise_providers.dart';
import '../../state/library_notifier.dart';
import '../../widgets/motion.dart';
import '../../widgets/poster_art.dart';
import '../../widgets/poster_card.dart';
import '../../widgets/progress_line.dart';

class FranchiseCard extends ConsumerWidget {
  const FranchiseCard({
    required this.franchise,
    this.height,
    this.reason,
    this.rank,
    super.key,
  });

  final Franchise franchise;
  final double? height;
  final String? reason;
  final int? rank;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final library = ref.watch(libraryProvider.select((s) => s.entries));
    final titles = ref.watch(knownTitlesProvider).value ?? const {};
    final done = [for (final id in franchise.items) franchiseItemDone(id, library, titles)];
    final watched = done.where((d) => d).length;
    final total = franchise.items.length;
    final nextId = franchise.items.where((id) => !franchiseItemDone(id, library, titles)).firstOrNull;
    final nextName = nextId == null ? null : titles[nextId]?.label;
    final status = watched == 0
        ? [
            if (franchise.subtitle.isNotEmpty) franchise.subtitle else '$total titles',
            if (franchise.years.isNotEmpty) franchise.years,
          ].join(' · ')
        : [
            watched == total ? 'All $total watched' : '$watched of $total watched',
            if (nextName != null && watched < total) 'Next: $nextName',
          ].join(' · ');
    final top = reason ?? (franchise.genres.isEmpty ? 'Franchise' : franchise.genres.take(2).join(' · '));
    return Semantics(
      button: true,
      label: [if (rank != null) 'Number $rank', franchise.name, status].join(', '),
      excludeSemantics: true,
      child: Pressable(
        scale: 0.97,
        onTap: () => context.push('/franchise/${franchise.id}'),
        child: SizedBox(
          height: height,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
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
                      colors: [Color(0x40000000), Color(0xD9000000)],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (rank != null) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Palette.accent,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '#$rank',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: Palette.accentInk,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ] else ...[
                            const Icon(LucideIcons.layers, size: 14, color: Palette.textSoft),
                            const SizedBox(width: 6),
                          ],
                          Expanded(
                            child: Text(
                              top,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Palette.textSoft,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        franchise.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.display(18),
                      ),
                      const SizedBox(height: 8),
                      SegmentedProgress(done: done.length > 40 ? done.sublist(0, 40) : done),
                      const SizedBox(height: 6),
                      Text(
                        status,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: Palette.textSoft),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class FranchiseRow extends StatelessWidget {
  const FranchiseRow({
    required this.heading,
    required this.standings,
    this.ranked = false,
    this.trailing,
    super.key,
  });

  final String heading;
  final List<FranchiseStanding> standings;
  final bool ranked;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    if (standings.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeading(heading, trailing: trailing),
        SizedBox(
          height: 140,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: standings.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) => SizedBox(
              width: 260,
              child: FranchiseCard(
                franchise: standings[i].franchise,
                rank: ranked ? i + 1 : null,
                reason: ranked ? null : standings[i].reason,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class SeeAllButton extends StatelessWidget {
  const SeeAllButton({required this.onTap, this.label = 'See all', super.key});

  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          const SizedBox(width: 2),
          const Icon(LucideIcons.chevronRight, size: 18),
        ],
      ),
    );
  }
}
