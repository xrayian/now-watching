import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../app/theme.dart';
import '../../state/core_providers.dart';
import '../../state/library_notifier.dart';
import '../../state/settings_notifier.dart';
import '../../widgets/choice_chips.dart';
import '../../widgets/poster_card.dart';
import '../../widgets/states.dart';
import '../../widgets/title_row.dart';
import 'library_providers.dart';

class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(libraryViewProvider);
    final segment = ref.watch(librarySegmentProvider);
    final user = ref.watch(authStateProvider).value;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: AsyncView(
          value: view,
          onRetry: () => ref.invalidate(libraryViewProvider),
          builder: (data) {
            final list = data.segments[segment]!;
            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  sliver: SliverList.list(
                    children: [
                      Text('Your library', style: AppTheme.display(28)),
                      if (user != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          user.isGuest ? 'Saved on this phone' : (user.email ?? user.name),
                          style: text.bodySmall?.copyWith(color: Palette.textMuted),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          _Stat(value: '${data.titlesWatched}', label: 'Titles watched'),
                          _Stat(value: '${data.episodesWatched}', label: 'Episodes'),
                          _Stat(value: '${data.hoursWatched}', label: 'Hours'),
                        ],
                      ),
                    ],
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 16),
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
                if (list.isEmpty)
                  SliverToBoxAdapter(child: _EmptySegment(segment: segment))
                else
                  SliverList.builder(
                    itemCount: list.length,
                    itemBuilder: (_, i) => TitleRow(
                      title: list[i],
                      trailing: segment == LibrarySegment.dropped
                          ? TextButton(
                              onPressed: () => ref
                                  .read(libraryProvider.notifier)
                                  .setDropped(list[i].id, false),
                              child: const Text('Restore'),
                            )
                          : null,
                    ),
                  ),
                const SliverToBoxAdapter(child: _SettingsSection()),
                const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        label: '$value $label',
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: AppTheme.display(26).copyWith(color: Palette.accent)),
            const SizedBox(height: 2),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Palette.textMuted),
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
    final (title, body) = switch (segment) {
      LibrarySegment.watching => ('Nothing in progress', 'Shows and films you’ve started show up here.'),
      LibrarySegment.watched => ('Nothing marked yet', 'Mark a show or film as watched and it lands here.'),
      LibrarySegment.saved => ('Your list is empty', 'Save titles you want to watch later.'),
      LibrarySegment.dropped => ('Nothing dropped', 'Shows you stop watching go here, out of your picks.'),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: MessageState(icon: LucideIcons.archive, title: title, body: body),
    );
  }
}

class _SettingsSection extends ConsumerWidget {
  const _SettingsSection();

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
      await ref.read(authRepositoryProvider).signOut();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeading('Settings'),
        SwitchListTile(
          secondary: const Icon(LucideIcons.eyeOff, size: 22),
          title: const Text('Hide spoilers'),
          subtitle: const Text('Blur episode details you haven’t reached'),
          value: settings.hideSpoilers,
          onChanged: notifier.setHideSpoilers,
        ),
        SwitchListTile(
          secondary: const Icon(LucideIcons.bell, size: 22),
          title: const Text('New episode alerts'),
          subtitle: const Text('For shows you’re watching'),
          value: settings.newEpisodeAlerts,
          onChanged: notifier.setAlerts,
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
          onTap: () => context.push('/sync'),
        ),
        ListTile(
          leading: const Icon(LucideIcons.scrollText, size: 22),
          title: const Text('Licences'),
          trailing: const Icon(LucideIcons.chevronRight, size: 20),
          onTap: () => context.push('/licences'),
        ),
        ListTile(
          leading: const Icon(LucideIcons.logOut, size: 22, color: Palette.danger),
          title: const Text('Sign out', style: TextStyle(color: Palette.danger)),
          onTap: () => _confirmSignOut(context, ref),
        ),
      ],
    );
  }
}
