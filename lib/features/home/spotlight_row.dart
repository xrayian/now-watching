import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../app/theme.dart';
import '../../domain/media_title.dart';
import '../../state/library_notifier.dart';
import '../../widgets/feedback.dart';
import '../../widgets/motion.dart';
import '../../widgets/poster_art.dart';
import '../../widgets/poster_card.dart';

class SpotlightRow extends ConsumerWidget {
  const SpotlightRow({required this.heading, required this.title, super.key});

  final String heading;
  final MediaTitle title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planned = ref.watch(libraryProvider.select((s) => s[title.id]?.saved ?? false));
    final text = Theme.of(context).textTheme;
    final meta = [
      title.kindLabel,
      if (title.year.isNotEmpty) title.year,
      if (title.score case final s? when title.votes >= 30) '★ ${s.toStringAsFixed(1)}',
    ].join(' · ');
    final overview = title.overview.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeading(heading),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Semantics(
            container: true,
            button: true,
            label: title.label,
            child: Pressable(
              scale: 0.985,
              onTap: () => context.push('/title/${title.id}'),
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Palette.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Palette.glassBorder),
                ),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: PosterArt(title: title, useBackdrop: true, showName: false, radius: 0),
                    ),
                    const Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0x00000000), Color(0x8C000000), Color(0xF2000000)],
                              stops: [0.2, 0.55, 1],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 104, 8, 16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  meta.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Palette.accentSoft,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  title.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.display(26, height: 1.05, spacing: -0.4),
                                ),
                                if (overview.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    overview,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.bodySmall?.copyWith(color: Palette.textSoft, height: 1.35),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            tooltip: planned ? 'Remove from Plan to watch' : 'Add to Plan to watch',
                            style: IconButton.styleFrom(
                              backgroundColor: Palette.glass,
                              side: const BorderSide(color: Palette.glassBorder),
                            ),
                            onPressed: () => togglePlanned(context, ref, title),
                            icon: PopSwitcher(
                              child: Icon(
                                planned ? LucideIcons.bookmarkCheck : LucideIcons.bookmarkPlus,
                                key: ValueKey(planned),
                                size: 20,
                                color: planned ? Palette.accent : Palette.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
