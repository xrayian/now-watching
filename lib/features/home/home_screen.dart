import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../app/theme.dart';
import '../../domain/franchise.dart';
import '../../domain/media_title.dart';
import '../../domain/progress.dart';
import '../../domain/recommender.dart';
import '../../domain/shelf.dart';
import '../../state/catalog_providers.dart';
import '../../state/core_providers.dart';
import '../../state/library_notifier.dart';
import '../../widgets/choice_chips.dart';
import '../../widgets/feedback.dart';
import '../../widgets/motion.dart';
import '../../widgets/nav_space.dart';
import '../../widgets/poster_art.dart';
import '../../widgets/poster_card.dart';
import '../../widgets/progress_line.dart';
import '../../widgets/states.dart';
import '../../widgets/user_avatar.dart';
import '../shell/tab_reselect.dart';
import 'home_providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    listenScrollToTop(ref, context, 0);
    final feed = ref.watch(homeFeedProvider);
    final filter = ref.watch(homeFilterProvider);
    final name = ref.watch(authStateProvider.select((s) => s.value?.firstName ?? 'you'));
    final top = MediaQuery.paddingOf(context).top;
    return RefreshIndicator(
      color: Palette.accent,
      edgeOffset: top,
      onRefresh: () async {
        unawaited(HapticFeedback.lightImpact());
        ref.read(catalogRepositoryProvider).refreshLists();
        ref
          ..invalidate(trendingProvider)
          ..invalidate(shelfProvider)
          ..invalidate(homeFeedProvider);
        try {
          await Future.wait<Object?>([
            ref.read(homeFeedProvider.future),
            for (final s in filter.shelves) ref.read(shelfProvider(s).future),
          ]);
        } on Exception {
          return;
        }
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, top + 4, 4, 0),
              child: SizedBox(
                height: 48,
                child: Row(
                  children: [
                    Semantics(
                      button: true,
                      label: 'Your library',
                      child: Pressable(
                        onTap: () => context.go('/library'),
                        child: const UserAvatar(size: 36),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Hi, $name',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.display(20),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Search',
                      iconSize: 22,
                      icon: const Icon(LucideIcons.search),
                      onPressed: () => context.go('/search'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: ChoiceRow<HomeFilter>(
                outlined: true,
                options: [for (final f in HomeFilter.values) (f, f.label)],
                selected: filter,
                onSelected: ref.read(homeFilterProvider.notifier).select,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: FadeThrough(
              child: KeyedSubtree(
                key: ValueKey((filter, feed.hasValue, feed.hasError)),
                child: _body(context, ref, feed, filter),
              ),
            ),
          ),
          const NavSpacer(),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, WidgetRef ref, AsyncValue<HomeFeed> feed, HomeFilter filter) {
    if (feed.value case final value?) return _Content(feed: value, filter: filter);
    if (feed.hasError) {
      return Padding(
        padding: const EdgeInsets.only(top: 48),
        child: ErrorState(onRetry: () => ref.invalidate(homeFeedProvider)),
      );
    }
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: LoadingBox(height: 470, radius: 12),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(16, 26, 16, 10),
          child: LoadingBox(height: 18, width: 160, radius: 4),
        ),
        _LoadingRow(),
      ],
    );
  }
}

class _LoadingRow extends StatelessWidget {
  const _LoadingRow();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 158,
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 4,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, _) => const LoadingBox(width: 108, height: 158),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.feed, required this.filter});

  final HomeFeed feed;
  final HomeFilter filter;

  @override
  Widget build(BuildContext context) {
    if (filter == HomeFilter.franchises) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeading('Your franchises', top: 16),
          for (final (i, f) in feed.franchises.indexed)
            FadeSlideIn(
              delay: Duration(milliseconds: 40 * i),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: FranchiseCard(franchise: f, height: 132),
              ),
            ),
        ],
      );
    }
    final groups = <String, List<MediaTitle>>{};
    for (final Pick p in feed.picks) {
      groups.putIfAbsent(p.reason, () => []).add(p.title);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (feed.slides.isNotEmpty) FadeSlideIn(child: _HeroCarousel(slides: feed.slides)),
        if (feed.continueWatching.isNotEmpty)
          FadeSlideIn(
            delay: const Duration(milliseconds: 60),
            child: _ContinueRow(titles: feed.continueWatching),
          ),
        for (final (i, e) in groups.entries.take(4).indexed)
          FadeSlideIn(
            delay: Duration(milliseconds: 90 + 30 * i),
            child: PosterRow(heading: e.key, titles: e.value),
          ),
        if (filter == HomeFilter.all && feed.franchises.isNotEmpty)
          _FranchiseRow(franchises: feed.franchises),
        if (filter == HomeFilter.all)
          PosterRow(heading: 'Popular right now', titles: feed.trending),
        for (final shelf in filter.shelves) _ShelfRow(shelf: shelf),
      ],
    );
  }
}

class _ShelfRow extends ConsumerWidget {
  const _ShelfRow({required this.shelf});

  final Shelf shelf;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final titles = ref.watch(shelfProvider(shelf));
    if (titles.value case final list?) {
      return FadeSlideIn(child: PosterRow(heading: shelf.label, titles: list));
    }
    if (titles.hasError) return const SizedBox.shrink();
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(16, 26, 16, 10),
          child: LoadingBox(height: 18, width: 160, radius: 4),
        ),
        _LoadingRow(),
      ],
    );
  }
}

class _HeroCarousel extends StatefulWidget {
  const _HeroCarousel({required this.slides});

  final List<HeroSlide> slides;

  @override
  State<_HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<_HeroCarousel> {
  final _controller = PageController(viewportFraction: 0.9);
  Timer? _timer;
  int _page = 0;
  bool _touched = false;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(_HeroCarousel old) {
    super.didUpdateWidget(old);
    if (_page >= widget.slides.length) _page = 0;
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    if (_touched || widget.slides.length < 2) return;
    _timer = Timer(const Duration(seconds: 7), () {
      if (!mounted || !_controller.hasClients) return;
      if (MediaQuery.disableAnimationsOf(context)) return;
      final next = (_page + 1) % widget.slides.length;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 650),
        curve: Motion.standard,
      );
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
    final slides = widget.slides;
    return Column(
      children: [
        const SizedBox(height: 12),
        SizedBox(
          height: 470,
          child: NotificationListener<ScrollStartNotification>(
            onNotification: (n) {
              if (n.dragDetails != null) {
                _touched = true;
                _timer?.cancel();
              }
              return false;
            },
            child: PageView.builder(
              controller: _controller,
              clipBehavior: Clip.none,
              itemCount: slides.length,
              onPageChanged: (i) {
                setState(() => _page = i);
                _schedule();
              },
              itemBuilder: (_, i) => AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  final page = _controller.hasClients && _controller.position.haveDimensions
                      ? _controller.page ?? _page.toDouble()
                      : _page.toDouble();
                  final distance = (page - i).abs().clamp(0.0, 1.0);
                  return Transform.scale(scale: 1 - distance * 0.06, child: child);
                },
                child: _Hero(
                  title: slides[i].title,
                  reason: slides[i].reason,
                  inProgress: slides[i].inProgress,
                ),
              ),
            ),
          ),
        ),
        if (slides.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < slides.length; i++)
                  AnimatedContainer(
                    duration: Motion.of(context, Motion.medium),
                    curve: Motion.standard,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _page ? 20 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == _page ? Palette.accent : Palette.track,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Hero extends ConsumerWidget {
  const _Hero({required this.title, required this.inProgress, this.reason});

  final MediaTitle title;
  final String? reason;
  final bool inProgress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(libraryProvider.select((s) => s[title.id]));
    final planned = p?.saved ?? false;
    final text = Theme.of(context).textTheme;
    final next = title.isSeries ? title.nextEpisode(p) : null;
    final eyebrow = inProgress ? 'CONTINUE WATCHING' : reason?.toUpperCase();
    void open() => context.push('/title/${title.id}');

    final Widget primary;
    if (inProgress) {
      primary = FilledButton.icon(
        style: _primaryStyle,
        onPressed: () => markNextStep(context, ref, title),
        icon: const Icon(LucideIcons.circleCheck),
        label: Text(next == null ? 'Mark watched' : 'Mark ${next.code}'),
      );
    } else if (title.isMovie) {
      primary = FilledButton.icon(
        style: _primaryStyle,
        onPressed: () => markNextStep(context, ref, title),
        icon: const Icon(LucideIcons.circleCheck),
        label: const Text('Seen it'),
      );
    } else {
      primary = FilledButton.icon(
        style: _primaryStyle,
        onPressed: open,
        icon: const Icon(LucideIcons.listVideo),
        label: const Text('Episodes'),
      );
    }

    final Widget secondary = inProgress
        ? FilledButton.icon(
            style: _secondaryStyle,
            onPressed: open,
            icon: const Icon(LucideIcons.info),
            label: const Text('Details'),
          )
        : FilledButton.icon(
            style: _secondaryStyle,
            onPressed: () => togglePlanned(context, ref, title),
            icon: PopSwitcher(
              child: Icon(
                planned ? LucideIcons.bookmarkCheck : LucideIcons.bookmarkPlus,
                key: ValueKey(planned),
                color: planned ? Palette.accent : Palette.text,
              ),
            ),
            label: const Text('Planned'),
          );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Semantics(
        container: true,
        label: title.label,
        child: Pressable(
          scale: 0.985,
          onTap: open,
          child: Container(
            height: 470,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [
                BoxShadow(color: Color(0x80000000), blurRadius: 30, offset: Offset(0, 12)),
              ],
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                PosterArt(title: title, showName: false, radius: 0),
                const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x00000000), Color(0x66000000), Color(0xF2000000)],
                        stops: [0.35, 0.6, 1],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (eyebrow case final e?)
                        Text(
                          e,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Palette.accentSoft,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.44,
                          ),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        title.name,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.display(40, height: 1, spacing: -0.8),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        inProgress
                            ? title.progressLine(p)
                            : [title.kindLabel, ...title.genres.take(2)].join(' · '),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodySmall?.copyWith(color: Palette.textSoft),
                      ),
                      if (inProgress) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: 160,
                          child: ProgressLine(value: title.progressFraction(p)),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(child: SizedBox(height: 46, child: primary)),
                          const SizedBox(width: 8),
                          Expanded(child: SizedBox(height: 46, child: secondary)),
                        ],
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

  static final _primaryStyle = FilledButton.styleFrom(
    backgroundColor: Palette.text,
    foregroundColor: Palette.black,
    padding: const EdgeInsets.symmetric(horizontal: 12),
  );

  static final _secondaryStyle = FilledButton.styleFrom(
    backgroundColor: const Color(0x99545454),
    foregroundColor: Palette.text,
    padding: const EdgeInsets.symmetric(horizontal: 12),
  );
}

class _ContinueRow extends ConsumerWidget {
  const _ContinueRow({required this.titles});

  final List<MediaTitle> titles;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading('Continue watching'),
        SizedBox(
          height: 216,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: titles.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) => _ContinueCard(title: titles[i]),
          ),
        ),
      ],
    );
  }
}

class _ContinueCard extends ConsumerWidget {
  const _ContinueCard({required this.title});

  final MediaTitle title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(libraryProvider.select((s) => s[title.id]));
    final next = title.isSeries ? title.nextEpisode(p) : null;
    final tag = next?.code ?? (title.isMovie ? 'Film' : null);
    return SizedBox(
      width: 120,
      child: Column(
        children: [
          Semantics(
            button: true,
            label: '${title.label}, ${title.progressLine(p)}',
            excludeSemantics: true,
            child: Pressable(
              onTap: () => context.push('/title/${title.id}'),
              child: SizedBox(
                width: 120,
                height: 172,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      PosterArt(title: title, showName: false, radius: 0),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x00000000), Color(0xCC000000)],
                            stops: [0.45, 1],
                          ),
                        ),
                      ),
                      if (tag != null)
                        Positioned(
                          top: 6,
                          left: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xCC000000),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              tag,
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      Positioned(
                        left: 8,
                        right: 8,
                        bottom: 12,
                        child: Text(
                          title.label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.display(16, height: 1.1),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: ProgressLine(
                          value: title.progressFraction(p),
                          height: 4,
                          radius: 0,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _SmallAction(
                  icon: LucideIcons.info,
                  tooltip: 'Details',
                  onTap: () => context.push('/title/${title.id}'),
                ),
                _SmallAction(
                  icon: LucideIcons.circleCheck,
                  tooltip: next == null ? 'Mark watched' : 'Mark ${next.code} watched',
                  onTap: () => markNextStep(context, ref, title),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SmallAction extends StatelessWidget {
  const _SmallAction({required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Pressable(
        onTap: onTap,
        scale: 0.85,
        child: SizedBox(
          width: 48,
          height: 44,
          child: Icon(icon, size: 22, color: Palette.textSecondary),
        ),
      ),
    );
  }
}

class _FranchiseRow extends StatelessWidget {
  const _FranchiseRow({required this.franchises});

  final List<Franchise> franchises;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading('Your franchises'),
        SizedBox(
          height: 132,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: franchises.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) => SizedBox(width: 248, child: FranchiseCard(franchise: franchises[i])),
          ),
        ),
      ],
    );
  }
}

class FranchiseCard extends ConsumerWidget {
  const FranchiseCard({required this.franchise, this.height, super.key});

  final Franchise franchise;
  final double? height;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final library = ref.watch(libraryProvider.select((s) => s.entries));
    final titles = ref.watch(knownTitlesProvider).value ?? const {};
    bool done(String id) {
      final p = library[id];
      final t = titles[id];
      if (t != null) return t.isWatched(p);
      return p?.movieWatched ?? false;
    }

    final watched = franchise.items.where(done).length;
    final total = franchise.items.length;
    final nextId = franchise.items.where((id) => !done(id)).firstOrNull;
    final nextName = nextId == null ? null : titles[nextId]?.label;
    final status = [
      '$watched of $total watched',
      if (nextName != null) 'Next: $nextName',
    ].join(' · ');
    return Semantics(
      button: true,
      label: '${franchise.name}, $status',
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
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00000000), Color(0x8C000000)],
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
                          const Icon(LucideIcons.layers, size: 14, color: Palette.textSoft),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              franchise.subtitle.isEmpty ? 'Franchise' : franchise.subtitle,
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
                      SegmentedProgress(done: [for (final id in franchise.items) done(id)]),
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
