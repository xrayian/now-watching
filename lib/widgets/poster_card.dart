import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../app/palette.dart';
import '../domain/media_title.dart';
import '../domain/progress.dart';
import '../state/library_notifier.dart';
import 'motion.dart';
import 'poster_art.dart';

class PosterCard extends ConsumerWidget {
  const PosterCard({
    required this.title,
    this.width = 108,
    this.height = 158,
    super.key,
  });

  final MediaTitle title;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final watched = ref.watch(
      libraryProvider.select((s) => title.isWatched(s[title.id])),
    );
    return Semantics(
      button: true,
      label: '${title.label}${watched ? ', watched' : ''}',
      excludeSemantics: true,
      child: Pressable(
        onTap: () => context.push('/title/${title.id}'),
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              PosterArt(title: title),
              Positioned(
                top: 6,
                right: 6,
                child: PopSwitcher(
                  child: watched
                      ? const WatchedBadge(key: ValueKey('seen'))
                      : const SizedBox.shrink(key: ValueKey('unseen')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class WatchedBadge extends StatelessWidget {
  const WatchedBadge({this.size = 22, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Palette.accent,
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: Color(0x66000000), blurRadius: 6)],
      ),
      child: Icon(LucideIcons.check, size: size * 0.64, color: Palette.accentInk),
    );
  }
}

class PosterRow extends StatelessWidget {
  const PosterRow({
    required this.heading,
    required this.titles,
    this.height = 158,
    this.first = false,
    super.key,
  });

  final String heading;
  final List<MediaTitle> titles;
  final double height;
  final bool first;

  @override
  Widget build(BuildContext context) {
    if (titles.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeading(heading, top: first ? 24 : 26),
        SizedBox(
          height: height,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: titles.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) => PosterCard(title: titles[i], height: height),
          ),
        ),
      ],
    );
  }
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(
    this.text, {
    this.trailing,
    this.top = 26,
    this.bottom = 10,
    this.size = 18,
    super.key,
  });

  final String text;
  final Widget? trailing;
  final double top;
  final double bottom;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, top, trailing == null ? 16 : 4, bottom),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                text,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: size),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
