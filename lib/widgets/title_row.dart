import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../app/palette.dart';
import '../domain/media_title.dart';
import '../domain/progress.dart';
import '../state/library_notifier.dart';
import 'poster_art.dart';
import 'motion.dart';
import 'poster_card.dart';
import 'progress_line.dart';

class TitleRow extends ConsumerWidget {
  const TitleRow({required this.title, this.onOpen, this.trailing, super.key});

  final MediaTitle title;
  final VoidCallback? onOpen;
  final Widget? trailing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(libraryProvider.select((s) => s[title.id]));
    final text = Theme.of(context).textTheme;
    final watched = title.isWatched(p);
    final status = watched
        ? 'Watched'
        : title.isInProgress(p)
            ? title.progressLine(p)
            : '${title.kindLabel} · ${title.year}';
    return InkWell(
      onTap: () {
        onOpen?.call();
        context.push('/title/${title.id}');
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        child: Row(
          children: [
            SizedBox(
              width: 124,
              height: 70,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    PosterArt(title: title, useBackdrop: true, showName: false, radius: 0),
                    if (!watched && title.isInProgress(p))
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: ProgressLine(value: title.progressFraction(p), height: 4, radius: 0),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.titleSmall),
                  const SizedBox(height: 4),
                  Text(
                    status,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(
                      color: watched ? Palette.success : Palette.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            trailing ??
                PopSwitcher(
                  child: watched
                      ? const WatchedBadge(key: ValueKey(true))
                      : const Icon(LucideIcons.chevronRight, key: ValueKey(false), size: 20, color: Palette.textFaint),
                ),
          ],
        ),
      ),
    );
  }
}
