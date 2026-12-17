import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../app/palette.dart';
import '../domain/media_title.dart';
import '../domain/progress.dart';
import '../state/library_notifier.dart';
import 'poster_art.dart';

class PosterCard extends ConsumerWidget {
  const PosterCard({required this.title, this.width = 112, super.key});

  final MediaTitle title;
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final watched = ref.watch(
      libraryProvider.select((s) => title.isWatched(s[title.id])),
    );
    return Semantics(
      button: true,
      label: '${title.label}${watched ? ', watched' : ''}',
      excludeSemantics: true,
      child: SizedBox(
        width: width,
        child: AspectRatio(
          aspectRatio: 2 / 3,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(4),
              onTap: () => context.push('/title/${title.id}'),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PosterArt(title: title),
                  if (watched)
                    const Positioned(top: 6, right: 6, child: WatchedBadge()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class WatchedBadge extends StatelessWidget {
  const WatchedBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: const BoxDecoration(
        color: Palette.accent,
        shape: BoxShape.circle,
      ),
      child: const Icon(LucideIcons.check, size: 14, color: Palette.accentInk),
    );
  }
}

class PosterRow extends StatelessWidget {
  const PosterRow({
    required this.heading,
    required this.titles,
    this.height = 168,
    super.key,
  });

  final String heading;
  final List<MediaTitle> titles;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (titles.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeading(heading),
        SizedBox(
          height: height,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: titles.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) => PosterCard(title: titles[i]),
          ),
        ),
      ],
    );
  }
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.text, {this.trailing, super.key});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 8, 10),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                text,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
