import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../app/theme.dart';
import '../../widgets/back_button.dart';

class LicencesScreen extends StatelessWidget {
  const LicencesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(leading: const AppBackButton()),
      body: ListView(
        padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Text('Licences', style: AppTheme.display(28)),
          ),
          const _LicenceTile(
            leading: Icon(LucideIcons.shapes, size: 22),
            title: 'Lucide icons',
            subtitle: 'ISC licence · interface icons',
            asset: 'assets/licenses/lucide.txt',
          ),
          const _LicenceTile(
            leading: FaIcon(FontAwesomeIcons.fontAwesome, size: 20, color: Palette.text),
            title: 'Font Awesome Free',
            subtitle: 'CC BY 4.0 icons, SIL OFL 1.1 font, MIT code · brand icons',
            asset: 'assets/licenses/font_awesome.txt',
          ),
          const _LicenceTile(
            leading: Icon(LucideIcons.smile, size: 22),
            title: 'Fluent Emoji',
            subtitle: 'MIT licence · profile picture art by Microsoft',
            asset: 'assets/licenses/fluent_emoji.txt',
          ),
          ExpansionTile(
            leading: const Icon(LucideIcons.clapperboard, size: 22),
            title: const Text('TMDB'),
            subtitle: const Text('Title data and artwork from TMDB'),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Text(
                'This product uses the TMDB API but is not endorsed or certified by TMDB.',
                style: text.bodySmall?.copyWith(color: Palette.textSecondary),
              ),
            ],
          ),
          const ListTile(
            leading: Icon(LucideIcons.star, size: 22),
            title: Text('Review scores'),
            subtitle: Text(
              'Anime scores from MyAnimeList and AniList · IMDb, Rotten Tomatoes and Metacritic scores via OMDb',
            ),
          ),
          const Divider(height: 24),
          ListTile(
            leading: const Icon(LucideIcons.package, size: 22),
            title: const Text('All open source licences'),
            subtitle: const Text('Every package this app is built with'),
            trailing: const Icon(LucideIcons.chevronRight, size: 20),
            onTap: () => showLicensePage(
              context: context,
              applicationName: 'now Watching',
            ),
          ),
        ],
      ),
    );
  }
}

class _LicenceTile extends StatefulWidget {
  const _LicenceTile({
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.asset,
  });

  final Widget leading;
  final String title;
  final String subtitle;
  final String asset;

  @override
  State<_LicenceTile> createState() => _LicenceTileState();
}

class _LicenceTileState extends State<_LicenceTile> {
  late final Future<String> _text = rootBundle.loadString(widget.asset);

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      leading: widget.leading,
      title: Text(widget.title),
      subtitle: Text(widget.subtitle),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        FutureBuilder<String>(
          future: _text,
          builder: (context, snapshot) => SelectableText(
            snapshot.data ?? '',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Palette.textSecondary,
              fontFamily: 'monospace',
            ),
          ),
        ),
      ],
    );
  }
}
