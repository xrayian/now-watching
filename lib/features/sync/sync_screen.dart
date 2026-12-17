import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../app/theme.dart';
import '../../domain/user_settings.dart';
import '../../state/settings_notifier.dart';
import '../../widgets/back_button.dart';
import '../../widgets/poster_card.dart';

class SyncScreen extends ConsumerWidget {
  const SyncScreen({super.key});

  static const List<(String, String, IconData?, FaIconData?)> _services = [
    ('MyAnimeList', 'Anime progress, episode by episode', LucideIcons.libraryBig, null),
    ('AniList', 'Anime and manga lists', LucideIcons.listChecks, null),
    ('Trakt', 'Shows and films you’ve checked in', LucideIcons.history, null),
    ('Letterboxd', 'Import your film diary', null, FontAwesomeIcons.letterboxd),
    ('IMDb', 'Import your ratings', null, FontAwesomeIcons.imdb),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rule = ref.watch(settingsProvider.select((s) => s.syncRule));
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(leading: const AppBackButton()),
      body: ListView(
        padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sync and import', style: AppTheme.display(28)),
                const SizedBox(height: 8),
                Text(
                  'Linking other services is coming in a later update. Your history already syncs across your own phones.',
                  style: text.bodyMedium?.copyWith(color: Palette.textSecondary),
                ),
              ],
            ),
          ),
          const SectionHeading('Services'),
          for (final (name, detail, icon, brand) in _services)
            ListTile(
              leading: brand != null
                  ? FaIcon(brand, size: 22, color: Palette.text)
                  : Icon(icon, size: 22),
              title: Text(name),
              subtitle: Text(detail),
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Palette.surfaceHigh,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text('Later', style: text.labelSmall?.copyWith(color: Palette.textMuted)),
              ),
            ),
          const SectionHeading('When two services disagree'),
          RadioGroup<SyncRule>(
            groupValue: rule,
            onChanged: (value) {
              if (value != null) ref.read(settingsProvider.notifier).setSyncRule(value);
            },
            child: const Column(
              children: [
                RadioListTile<SyncRule>(
                  value: SyncRule.furthest,
                  title: Text('Keep the furthest progress'),
                  subtitle: Text('Recommended. Never loses an episode you watched.'),
                ),
                RadioListTile<SyncRule>(
                  value: SyncRule.ask,
                  title: Text('Ask me each time'),
                  subtitle: Text('You choose whenever two services disagree.'),
                ),
                RadioListTile<SyncRule>(
                  value: SyncRule.appWins,
                  title: Text('This app wins'),
                  subtitle: Text('Overwrites the other service.'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
