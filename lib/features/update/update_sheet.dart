import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/env.dart';
import '../../app/palette.dart';
import '../../app/theme.dart';
import '../../domain/app_update.dart';
import '../../state/update_providers.dart';
import '../../widgets/feedback.dart';

Future<void> showUpdateSheet(BuildContext context, AppUpdate update) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Palette.surface,
      builder: (_) => _UpdateSheet(update: update),
    );

class UpdateTile extends ConsumerWidget {
  const UpdateTile({super.key});

  Future<void> _check(BuildContext context, UpdateNotifier updates) async {
    final result = await updates.checkNow();
    if (!context.mounted) return;
    final update = result.update;
    if (update != null) return showUpdateSheet(context, update);
    showNote(
      context,
      result.ok ? 'You’re on the latest version' : 'Couldn’t check for updates',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(updateSourceProvider) == null) return const SizedBox.shrink();
    return ListTile(
      leading: const Icon(LucideIcons.refreshCw, size: 22),
      title: const Text('Check for updates'),
      subtitle: Text(
        Env.appVersion.isEmpty ? 'Development build' : 'Version ${Env.appVersion}',
      ),
      onTap: () {
        final updates = ref.read(updateProvider.notifier);
        final nav = Navigator.of(context)..pop();
        _check(nav.context, updates);
      },
    );
  }
}

class _UpdateSheet extends ConsumerWidget {
  const _UpdateSheet({required this.update});

  final AppUpdate update;

  static const _notesLines = 8;
  static const _notesHeight = 1.45;

  Future<bool> _open(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Exception {
      return false;
    }
  }

  Future<void> _download(BuildContext context) async {
    final root = (Navigator.of(context)..pop()).context;
    final opened = await _open(update.downloadUrl);
    if (!opened && root.mounted) showNote(root, 'Couldn’t open the download');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = update.notes.trim();
    final style = AppTheme.ui(14, color: Palette.textSecondary, height: _notesHeight);
    final maxNotes = MediaQuery.textScalerOf(context).scale(14) * _notesHeight * _notesLines;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.paddingOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('now Watching ${update.version} is out', style: AppTheme.display(22)),
          const SizedBox(height: 4),
          Text(
            'A new version is ready to download.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (notes.isNotEmpty) ...[
            const SizedBox(height: 16),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxNotes),
              child: SingleChildScrollView(child: Text(notes, style: style)),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => _download(context),
            icon: const Icon(LucideIcons.download),
            label: const Text('Download'),
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: () {
              ref.read(updateProvider.notifier).dismiss(update);
              Navigator.of(context).pop();
            },
            child: const Text('Later'),
          ),
        ],
      ),
    );
  }
}
