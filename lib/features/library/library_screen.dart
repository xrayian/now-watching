import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../app/theme.dart';
import '../../domain/media_title.dart';
import '../../state/core_providers.dart';
import '../../state/library_notifier.dart';
import '../../state/settings_notifier.dart';
import '../../widgets/choice_chips.dart';
import '../../widgets/motion.dart';
import '../../widgets/nav_space.dart';
import '../../widgets/poster_art.dart';
import '../../widgets/states.dart';
import '../../widgets/title_row.dart';
import '../../widgets/user_avatar.dart';
import '../shell/tab_reselect.dart';
import '../update/update_sheet.dart';
import 'library_providers.dart';

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    listenScrollToTop(ref, context, 3);
    final view = ref.watch(libraryViewProvider);
    final segment = ref.watch(librarySegmentProvider);
    final tabsHeight = 52 + (MediaQuery.textScalerOf(context).scale(14) - 14).clamp(0.0, 20.0) * 1.5;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: AsyncView(
          value: view,
          onRetry: () => ref.invalidate(libraryViewProvider),
          builder: (data) {
            return CustomScrollView(
              slivers: [
                const SliverToBoxAdapter(child: _ProfileHeader()),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      children: [
                        _Stat(value: data.titlesWatched, label: 'Titles'),
                        const SizedBox(width: 8),
                        _Stat(value: data.episodesWatched, label: 'Episodes'),
                        const SizedBox(width: 8),
                        _Stat(value: data.hoursWatched, label: 'Hours'),
                      ],
                    ),
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 8)),
                SliverAppBar(
                  primary: false,
                  floating: true,
                  snap: true,
                  automaticallyImplyLeading: false,
                  toolbarHeight: 0,
                  backgroundColor: Palette.black,
                  surfaceTintColor: Colors.transparent,
                  scrolledUnderElevation: 0,
                  bottom: PreferredSize(
                    preferredSize: Size.fromHeight(tabsHeight),
                    child: SizedBox(
                      height: tabsHeight,
                      child: Align(
                        alignment: Alignment.bottomLeft,
                        child: UnderlineTabs<LibrarySegment>(
                          options: [
                            for (final s in LibrarySegment.values)
                              (s, '${s.label} ${data.segments[s]!.length}'),
                          ],
                          selected: segment,
                          onSelected: ref.read(librarySegmentProvider.notifier).select,
                        ),
                      ),
                    ),
                  ),
                ),
                if (segment == LibrarySegment.watched)
                  const _Diary()
                else
                  SliverToBoxAdapter(
                    child: FadeThrough(
                      child: KeyedSubtree(
                        key: ValueKey(segment),
                        child: _SegmentList(segment: segment, titles: data.segments[segment]!),
                      ),
                    ),
                  ),
                const NavSpacer(),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ProfileHeader extends ConsumerWidget {
  const _ProfileHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).value;
    final name = user?.name.trim() ?? '';
    final sub = user == null
        ? ''
        : user.isGuest
            ? 'Saved on this phone'
            : (user.email ?? '');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 0),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Change profile picture',
            child: Pressable(
              onTap: () => showAvatarPicker(context, ref),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const UserAvatar(size: 64),
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: Palette.surfaceRaised,
                        shape: BoxShape.circle,
                        border: Border.all(color: Palette.background, width: 2),
                      ),
                      child: const Icon(LucideIcons.pencil, size: 12, color: Palette.text),
                    ),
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
                Text(
                  name.isEmpty ? 'Your library' : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.display(24),
                ),
                if (sub.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Settings',
            iconSize: 22,
            icon: const Icon(LucideIcons.settings),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              showDragHandle: true,
              backgroundColor: Palette.surface,
              builder: (_) => const _SettingsSheet(),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        label: '$value $label',
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Palette.surface,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(end: value.toDouble()),
                duration: Motion.of(context, const Duration(milliseconds: 700)),
                curve: Motion.decelerate,
                builder: (_, v, _) => Text(
                  '${v.round()}',
                  style: AppTheme.display(22).copyWith(color: Palette.accent),
                ),
              ),
              const SizedBox(height: 2),
              Text(label, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _SegmentList extends ConsumerWidget {
  const _SegmentList({required this.segment, required this.titles});

  final LibrarySegment segment;
  final List<MediaTitle> titles;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (titles.isEmpty) return _EmptySegment(segment: segment);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        children: [
          for (final (i, t) in titles.indexed)
            FadeSlideIn(
              delay: Duration(milliseconds: 25 * i.clamp(0, 10)),
              offset: 10,
              child: TitleRow(
                title: t,
                trailing: segment == LibrarySegment.dropped
                    ? TextButton(
                        onPressed: () => ref.read(libraryProvider.notifier).setDropped(t.id, false),
                        child: const Text('Restore'),
                      )
                    : null,
              ),
            ),
        ],
      ),
    );
  }
}

class _Diary extends ConsumerWidget {
  const _Diary();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final diary = ref.watch(watchDiaryProvider);
    final filter = ref.watch(diaryFilterProvider);
    final data = diary.value;
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: ChoiceRow<DiaryFilter>(
              options: [for (final f in DiaryFilter.values) (f, f.label)],
              selected: filter,
              onSelected: ref.read(diaryFilterProvider.notifier).select,
            ),
          ),
        ),
        if (data == null)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: LoadingBox(height: 160, radius: 8),
            ),
          )
        else if (data.isEmpty)
          const SliverToBoxAdapter(child: _EmptySegment(segment: LibrarySegment.watched))
        else ...[
          SliverToBoxAdapter(child: _DiaryPulse(diary: data)),
          for (final month in data.months) ...[
            SliverToBoxAdapter(child: _MonthHeader(month: month)),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 108 / 158,
                ),
                itemCount: month.entries.length,
                itemBuilder: (_, i) => FadeSlideIn(
                  delay: Duration(milliseconds: 30 * i.clamp(0, 9)),
                  offset: 10,
                  child: _DiaryPoster(entry: month.entries[i]),
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }
}

const _months = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

class _DiaryPulse extends StatelessWidget {
  const _DiaryPulse({required this.diary});

  final WatchDiary diary;

  @override
  Widget build(BuildContext context) {
    final peak = diary.genres.fold(1, (m, g) => g.count > m ? g.count : m);
    final duration = Motion.of(context, const Duration(milliseconds: 600));
    final text = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: Palette.surface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            diary.total == 1 ? '1 title watched' : '${diary.total} titles watched',
            style: text.titleSmall,
          ),
          const SizedBox(height: 4),
          Text(
            diary.topGenre == null ? 'Your genres show up here' : 'Mostly ${diary.topGenre}',
            style: text.bodySmall,
          ),
          if (diary.genres.isNotEmpty) const SizedBox(height: 14),
          for (final (i, g) in diary.genres.indexed)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
              child: Semantics(
                label: '${g.name}, ${g.count} watched',
                excludeSemantics: true,
                child: Row(
                  children: [
                    SizedBox(
                      width: 96,
                      child: Text(
                        g.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: i == 0 ? Palette.text : Palette.textSecondary,
                          fontWeight: i == 0 ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (_, box) => Align(
                          alignment: Alignment.centerLeft,
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(end: g.count / peak),
                            duration: duration,
                            curve: Motion.decelerate,
                            builder: (_, v, _) => Container(
                              width: 6 + (box.maxWidth - 6) * v,
                              height: 10,
                              decoration: BoxDecoration(
                                color: i == 0 ? Palette.accent : Palette.track,
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 32,
                      child: Text(
                        '${g.count}',
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: 12, color: Palette.textMuted),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({required this.month});

  final DiaryMonth month;

  @override
  Widget build(BuildContext context) {
    final m = month.month;
    final now = DateTime.now();
    final label = m == null
        ? 'Earlier'
        : m.year == now.year
            ? _months[m.month - 1]
            : '${_months[m.month - 1]} ${m.year}';
    final hours = month.minutes ~/ 60;
    final bits = [
      month.entries.length == 1 ? '1 title' : '${month.entries.length} titles',
      if (month.episodes > 0) '${month.episodes} ep',
      if (hours > 0) '$hours h',
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(label, style: AppTheme.display(18)),
            ),
          ),
          Text(bits, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _DiaryPoster extends StatelessWidget {
  const _DiaryPoster({required this.entry});

  final DiaryEntry entry;

  @override
  Widget build(BuildContext context) {
    final t = entry.title;
    return Semantics(
      button: true,
      label: [t.label, if (entry.liked) 'liked', if (entry.disliked) 'not for me'].join(', '),
      excludeSemantics: true,
      child: Pressable(
        onTap: () => context.push('/title/${t.id}'),
        child: Stack(
          fit: StackFit.expand,
          children: [
            PosterArt(title: t),
            if (entry.liked || entry.disliked)
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: entry.liked ? Palette.accent : const Color(0xCC000000),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    entry.liked ? LucideIcons.thumbsUp : LucideIcons.thumbsDown,
                    size: 12,
                    color: entry.liked ? Palette.accentInk : Palette.text,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EmptySegment extends StatelessWidget {
  const _EmptySegment({required this.segment});

  final LibrarySegment segment;

  @override
  Widget build(BuildContext context) {
    final (icon, title, body) = switch (segment) {
      LibrarySegment.watching => (LucideIcons.play, 'Nothing in progress', 'Shows and films you’ve started show up here.'),
      LibrarySegment.watched => (LucideIcons.calendarCheck, 'Your diary is empty', 'Finish a show or film and it lands here, by month.'),
      LibrarySegment.saved => (LucideIcons.bookmarkPlus, 'Nothing planned yet', 'Tap Planned on any title to line it up for later.'),
      LibrarySegment.dropped => (LucideIcons.archive, 'Nothing dropped', 'Shows you stop watching go here, out of your picks.'),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: MessageState(icon: icon, title: title, body: body),
    );
  }
}

class _SettingsSheet extends ConsumerWidget {
  const _SettingsSheet();

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final guest = ref.read(authStateProvider).value?.isGuest ?? false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: Text(
          guest
              ? 'Your history stays on this phone, and comes back when you start again.'
              : 'Your history is saved to your account. Sign back in any time to see it.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sign out')),
        ],
      ),
    );
    if (ok ?? false) {
      await ref.read(libraryProvider.notifier).flush();
      if (context.mounted) Navigator.of(context).pop();
      await ref.read(authRepositoryProvider).signOut();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text('Settings', style: AppTheme.display(24)),
            ),
            ListTile(
              leading: const UserAvatar(size: 28, ring: false),
              title: const Text('Profile picture'),
              subtitle: const Text('Your Google photo or a 3D emoji'),
              onTap: () {
                final nav = Navigator.of(context)..pop();
                showAvatarPicker(nav.context, ref);
              },
            ),
            const _AccentPicker(),
            SwitchListTile(
              secondary: const Icon(LucideIcons.eyeOff, size: 22),
              title: const Text('Hide spoilers'),
              subtitle: const Text('Blur episode details you haven’t reached'),
              value: settings.hideSpoilers,
              onChanged: notifier.setHideSpoilers,
            ),
            if (settings.dismissed.isNotEmpty)
              ListTile(
                leading: const Icon(LucideIcons.rotateCcw, size: 22),
                title: const Text('Bring back hidden picks'),
                subtitle: Text('${settings.dismissed.length} marked “Not for me”'),
                onTap: notifier.clearDismissed,
              ),
            ListTile(
              leading: const Icon(LucideIcons.gitCompareArrows, size: 22),
              title: const Text('Sync and import'),
              trailing: const Icon(LucideIcons.chevronRight, size: 20),
              onTap: () {
                Navigator.of(context).pop();
                context.push('/sync');
              },
            ),
            const UpdateTile(),
            ListTile(
              leading: const Icon(LucideIcons.scrollText, size: 22),
              title: const Text('Licences'),
              trailing: const Icon(LucideIcons.chevronRight, size: 20),
              onTap: () {
                Navigator.of(context).pop();
                context.push('/licences');
              },
            ),
            ListTile(
              leading: const Icon(LucideIcons.logOut, size: 22, color: Palette.danger),
              title: const Text('Sign out', style: TextStyle(color: Palette.danger)),
              onTap: () => _confirmSignOut(context, ref),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _AccentPicker extends ConsumerWidget {
  const _AccentPicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(settingsProvider.select((s) => s.accent));
    final active = AccentScheme.byId(current).id;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.palette, size: 22),
              const SizedBox(width: 16),
              Text('Accent colour', style: Theme.of(context).textTheme.titleSmall),
              const Spacer(),
              Text(
                AccentScheme.byId(current).name,
                style: const TextStyle(fontSize: 13, color: Palette.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final scheme in AccentScheme.all)
                  Semantics(
                    button: true,
                    selected: scheme.id == active,
                    label: scheme.name,
                    excludeSemantics: true,
                    child: Pressable(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        ref.read(settingsProvider.notifier).setAccent(scheme.id);
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: AnimatedContainer(
                          duration: Motion.of(context, Motion.short),
                          width: 44,
                          height: 44,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: scheme.id == active ? Palette.text : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [scheme.soft, scheme.accent, scheme.deep],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            child: scheme.id == active
                                ? Icon(LucideIcons.check, size: 18, color: scheme.ink)
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
