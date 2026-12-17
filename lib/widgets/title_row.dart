import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../app/palette.dart';
import '../domain/media_title.dart';
import '../domain/progress.dart';
import '../state/library_notifier.dart';
import 'poster_art.dart';
import 'poster_card.dart';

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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
          children: [
            SizedBox(
              width: 108,
              height: 61,
              child: PosterArt(title: title, useBackdrop: true, showName: false),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.titleSmall),
                  const SizedBox(height: 2),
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
            trailing ?? (watched ? const WatchedBadge() : const Icon(LucideIcons.chevronRight, size: 20, color: Palette.textFaint)),
          ],
        ),
      ),
    );
  }
}
