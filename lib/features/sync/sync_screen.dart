import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/env.dart';
import '../../app/palette.dart';
import '../../app/theme.dart';
import '../../domain/import_entry.dart';
import '../../domain/user_settings.dart';
import '../../state/import_notifier.dart';
import '../../state/settings_notifier.dart';
import '../../widgets/back_button.dart';
import '../../widgets/poster_card.dart';

class _Service {
  const _Service({
    required this.source,
    required this.detail,
    this.icon,
    this.brand,
    this.account = false,
    this.file,
  });

  final ImportSource source;
  final String detail;
  final IconData? icon;
  final FaIconData? brand;
  final bool account;
  final String? file;
}

class SyncScreen extends ConsumerWidget {
  const SyncScreen({super.key});

  static const _services = [
    _Service(
      source: ImportSource.myAnimeList,
      detail: 'Anime you’ve watched, episode by episode',
      icon: LucideIcons.libraryBig,
      account: Env.malClientId != '',
      file:
          'On MyAnimeList, open your profile menu, choose Export, export your anime list and download it. Then pick the .xml or .xml.gz file here.',
    ),
    _Service(
      source: ImportSource.aniList,
      detail: 'Your public anime list, by username',
      icon: LucideIcons.listChecks,
      account: true,
    ),
    _Service(
      source: ImportSource.trakt,
      detail: 'Shows and films you’ve checked in',
      icon: LucideIcons.history,
      account: Env.traktClientId != '',
    ),
    _Service(
      source: ImportSource.letterboxd,
      detail: 'Your film diary and watchlist',
      brand: FontAwesomeIcons.letterboxd,
      file:
          'On Letterboxd, open Settings, then Data, and choose Export your data. Unzip the download, then pick watched.csv, ratings.csv or watchlist.csv.',
    ),
    _Service(
      source: ImportSource.imdb,
      detail: 'Your ratings and watchlist',
      brand: FontAwesomeIcons.imdb,
      file:
          'On IMDb, open Your ratings or your Watchlist, tap the menu and choose Export. Then pick the .csv file here.',
    ),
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
                  'Bring in what you’ve watched elsewhere. You’ll see everything before it’s added, and your history already syncs across your own phones.',
                  style: text.bodyMedium?.copyWith(color: Palette.textSecondary),
                ),
              ],
            ),
          ),
          const SectionHeading('Import from'),
          for (final s in _services)
            ListTile(
              enabled: s.account || s.file != null,
              leading: s.brand != null
                  ? FaIcon(s.brand, size: 22, color: Palette.text)
                  : Icon(s.icon, size: 22),
              title: Text(s.source.label),
              subtitle: Text(
                s.account || s.file != null ? s.detail : 'Not set up in this version yet',
              ),
              trailing: const Icon(LucideIcons.chevronRight, size: 20),
              onTap: () => _open(context, ref, s),
            ),
          const SectionHeading('When an import disagrees with you'),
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
                  subtitle: Text('Recommended. Adds what’s new and never removes an episode.'),
                ),
                RadioListTile<SyncRule>(
                  value: SyncRule.ask,
                  title: Text('Ask me each time'),
                  subtitle: Text('You pick which titles you already track get updated.'),
                ),
                RadioListTile<SyncRule>(
                  value: SyncRule.appWins,
                  title: Text('This app wins'),
                  subtitle: Text('Only adds new titles. Ones you track stay as they are.'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _open(BuildContext context, WidgetRef ref, _Service s) async {
    final choice = s.account && s.file == null
        ? _Way.account
        : !s.account && s.file != null
        ? _Way.file
        : await _pickWay(context, s);
    if (choice == null || !context.mounted) return;
    if (choice == _Way.account) {
      final name = await _askUsername(context, s.source);
      if (name == null || name.isEmpty || !context.mounted) return;
      final notifier = ref.read(importProvider.notifier);
      unawaited(context.push('/import'));
      await notifier.fromAccount(s.source, name);
      return;
    }
    final go = await _explainFile(context, s);
    if (go != true || !context.mounted) return;
    final picked = await FilePicker.pickFiles(type: FileType.any);
    final file = picked.singleOrNull;
    final String? path = file?.path;
    if (file == null || path == null || !context.mounted) return;
    final List<int> bytes;
    try {
      bytes = await File(path).readAsBytes();
    } on FileSystemException {
      return;
    }
    if (!context.mounted) return;
    final notifier = ref.read(importProvider.notifier);
    unawaited(context.push('/import'));
    await notifier.fromFile(s.source, file.name, bytes);
  }

  Future<_Way?> _pickWay(BuildContext context, _Service s) => showModalBottomSheet<_Way>(
    context: context,
    showDragHandle: true,
    backgroundColor: Palette.surface,
    builder: (context) => SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text('Import from ${s.source.label}', style: AppTheme.display(22)),
          ),
          ListTile(
            leading: const Icon(LucideIcons.atSign, size: 22),
            title: const Text('With your username'),
            subtitle: const Text('Quickest. Your list needs to be public.'),
            onTap: () => Navigator.pop(context, _Way.account),
          ),
          ListTile(
            leading: const Icon(LucideIcons.fileUp, size: 22),
            title: const Text('From an export file'),
            subtitle: const Text('Works for private lists too'),
            onTap: () => Navigator.pop(context, _Way.file),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );

  Future<bool?> _explainFile(BuildContext context, _Service s) => showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    backgroundColor: Palette.surface,
    builder: (context) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Import from ${s.source.label}', style: AppTheme.display(22)),
            const SizedBox(height: 8),
            Text(
              s.file ?? '',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Palette.textSecondary),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => Navigator.pop(context, true),
              icon: const Icon(LucideIcons.fileUp, size: 20),
              label: const Text('Choose file'),
            ),
          ],
        ),
      ),
    ),
  );

  Future<String?> _askUsername(BuildContext context, ImportSource source) {
    var value = '';
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${source.label} username'),
        content: TextField(
          autofocus: true,
          autocorrect: false,
          textInputAction: TextInputAction.go,
          decoration: const InputDecoration(hintText: 'Username'),
          onChanged: (v) => value = v,
          onSubmitted: (v) => Navigator.pop(context, v.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, value.trim()),
            child: const Text('Import'),
          ),
        ],
      ),
    );
  }
}

enum _Way { account, file }
