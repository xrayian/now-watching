import 'dart:async';
import 'dart:math';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../app/theme.dart';
import '../../domain/watch_facts.dart';
import '../../widgets/motion.dart';

class FactCarousel extends StatefulWidget {
  const FactCarousel({required this.facts, super.key});

  final List<WatchFact> facts;

  @override
  State<FactCarousel> createState() => _FactCarouselState();
}

class _FactCarouselState extends State<FactCarousel> {
  static const _origin = 64000;
  static const _interval = Duration(seconds: 7);

  final _seed = Random().nextInt(1 << 31);
  late final PageController _controller = PageController(
    viewportFraction: 0.9,
    initialPage: _origin + _seed % 997,
  );
  late List<WatchFact> _order = _shuffle(widget.facts);
  late int _page = _controller.initialPage;
  Timer? _timer;

  List<WatchFact> _shuffle(List<WatchFact> facts) => [...facts]..shuffle(Random(_seed));

  @override
  void didUpdateWidget(FactCarousel old) {
    super.didUpdateWidget(old);
    if (!identical(old.facts, widget.facts)) _order = _shuffle(widget.facts);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    if (_order.length < 2 || MediaQuery.disableAnimationsOf(context)) return;
    _timer = Timer(_interval, () {
      if (!mounted || !_controller.hasClients) return;
      _controller.nextPage(duration: Motion.long, curve: Motion.standard);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;
    if (order.isEmpty) return const _EmptyFacts();
    final scale = (MediaQuery.textScalerOf(context).scale(16) / 16).clamp(1.0, 2.0);
    final active = _page % order.length;
    final height = 132 + 56 * (scale - 1);
    if (order.length == 1) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: SizedBox(height: height, child: _FactCard(fact: order.single)),
      );
    }
    return Column(
      children: [
        SizedBox(
          height: height,
          child: NotificationListener<ScrollNotification>(
            onNotification: (n) {
              if (n is ScrollStartNotification && n.dragDetails != null) _timer?.cancel();
              if (n is ScrollEndNotification) _schedule();
              return false;
            },
            child: PageView.builder(
              controller: _controller,
              padEnds: false,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.only(left: 16),
                child: _FactCard(fact: order[i % order.length]),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: ExcludeSemantics(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < order.length; i++)
                  AnimatedContainer(
                    duration: Motion.of(context, Motion.medium),
                    curve: Motion.standard,
                    margin: const EdgeInsets.symmetric(horizontal: 2.5),
                    width: i == active ? 16 : 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: i == active ? Palette.accent : Palette.track,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FactCard extends StatelessWidget {
  const _FactCard({required this.fact});

  final WatchFact fact;

  @override
  Widget build(BuildContext context) {
    final icon = _iconFor(fact.kind);
    return Semantics(
      label: '${fact.eyebrow}. ${fact.value}. ${fact.caption}',
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: Palette.glassBorder),
            borderRadius: BorderRadius.circular(16),
            gradient: RadialGradient(
              center: const Alignment(1.1, -1.2),
              radius: 1.4,
              colors: [Palette.accent.withAlpha(0x38), Palette.surface],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                right: -18,
                bottom: -22,
                child: Icon(icon, size: 112, color: Palette.accent.withAlpha(0x1F)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(color: Palette.accent, shape: BoxShape.circle),
                          child: Icon(icon, size: 14, color: Palette.accentInk),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            fact.eyebrow.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              letterSpacing: 1.2,
                              fontWeight: FontWeight.w700,
                              color: Palette.accentSoft,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      fact.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.display(26),
                    ),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.only(right: 48),
                      child: Text(
                        fact.caption,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, height: 1.3, color: Palette.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyFacts extends StatelessWidget {
  const _EmptyFacts();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Palette.surface,
        border: Border.all(color: Palette.glassBorder),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.sparkles, size: 20, color: Palette.accent),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Watch a few more things and fun facts about your taste show up here.',
              style: TextStyle(fontSize: 13, height: 1.3, color: Palette.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

IconData _iconFor(FactKind kind) => switch (kind) {
  FactKind.marathon => LucideIcons.timer,
  FactKind.genre => LucideIcons.shapes,
  FactKind.binge => LucideIcons.listVideo,
  FactKind.actor => LucideIcons.star,
  FactKind.creator => LucideIcons.clapperboard,
  FactKind.network => LucideIcons.layers,
  FactKind.decade => LucideIcons.calendarClock,
  FactKind.oldest => LucideIcons.history,
  FactKind.longestFilm => LucideIcons.play,
  FactKind.anime => LucideIcons.sparkles,
  FactKind.finishRate => LucideIcons.circleCheck,
  FactKind.liked => LucideIcons.thumbsUp,
  FactKind.backlog => LucideIcons.bookmarkPlus,
  FactKind.busiestMonth => LucideIcons.calendarCheck,
};
