import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../domain/media_title.dart';
import '../../domain/progress.dart';
import '../../domain/title_progress.dart';
import '../../state/library_notifier.dart';
import '../../state/settings_notifier.dart';
import '../../widgets/feedback.dart';
import 'resume_editor.dart';

Future<void> markEpisode(
  BuildContext context,
  WidgetRef ref,
  MediaTitle title,
  EpisodeRef ep,
) async {
  final library = ref.read(libraryProvider.notifier);
  final gaps = library.gapsBefore(title, ep.season.number, ep.episode.number);
  if (gaps == 0) {
    library.setEpisodes(title, ep.season.number, [ep.episode.number], true);
    showUndoable(context, ref, 'Marked ${ep.code} as watched');
    return;
  }
  final all = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    backgroundColor: Palette.surface,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Also mark the earlier episodes?', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              '$gaps earlier ${gaps == 1 ? 'episode isn’t' : 'episodes aren’t'} marked yet.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Palette.textSecondary),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 46,
              child: FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text('Mark everything up to ${ep.code}'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 46,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text('Only ${ep.code}'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  if (all == null || !context.mounted) return;
  if (all) {
    library.markEpisodesUpTo(title, ep.season.number, ep.episode.number);
    showUndoable(context, ref, 'Marked everything up to ${ep.code}');
  } else {
    library.setEpisodes(title, ep.season.number, [ep.episode.number], true);
    showUndoable(context, ref, 'Marked ${ep.code} as watched');
  }
}

Future<void> showEpisodeSheet(
  BuildContext context,
  MediaTitle title,
  EpisodeRef ep,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  backgroundColor: Palette.surface,
  builder: (_) => EpisodeSheet(title: title, initial: ep),
);

class EpisodeSheet extends ConsumerStatefulWidget {
  const EpisodeSheet({required this.title, required this.initial, super.key});

  final MediaTitle title;
  final EpisodeRef initial;

  @override
  ConsumerState<EpisodeSheet> createState() => _EpisodeSheetState();
}

class _EpisodeSheetState extends ConsumerState<EpisodeSheet> {
  late EpisodeRef _ep = widget.initial;
  bool _revealed = false;
  bool _editingResume = false;
  int _seconds = 0;

  void _go(EpisodeRef? next) {
    if (next == null) return;
    setState(() {
      _ep = next;
      _revealed = false;
      _editingResume = false;
    });
  }

  void _startResume(TitleProgress? p) {
    final r = p?.resume;
    setState(() {
      _seconds = r != null && r.isAt(_ep.season.number, _ep.episode.number) ? r.seconds : 0;
      _editingResume = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.title;
    final p = ref.watch(libraryProvider.select((s) => s[title.id]));
    final hideSpoilers = ref.watch(settingsProvider.select((s) => s.hideSpoilers));
    final text = Theme.of(context).textTheme;
    final s = _ep.season.number;
    final e = _ep.episode.number;
    final watched = p?.hasEpisode(s, e) ?? false;
    final next = title.nextEpisode(p);
    final reached = watched || (next != null && next.season.number == s && next.episode.number == e);
    final blur = hideSpoilers && !reached && !_revealed;
    final r = p?.resume;
    final resumeHere = r != null && r.isAt(s, e);
    final library = ref.read(libraryProvider.notifier);
    final out = _ep.season.isEpisodeOut(_ep.episode);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              [
                _ep.code,
                if (!out) _airLine(_ep) else if (_ep.episode.runtime > 0) formatRuntime(_ep.episode.runtime),
              ].join(' · '),
              style: text.labelMedium?.copyWith(color: Palette.textMuted),
            ),
            const SizedBox(height: 4),
            Text(_ep.episode.title, style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            if (_ep.episode.overview.isEmpty)
              Text('No synopsis yet.', style: text.bodyMedium?.copyWith(color: Palette.textMuted))
            else if (blur)
              Semantics(
                button: true,
                label: 'Synopsis hidden to avoid spoilers. Tap to reveal.',
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: () => setState(() => _revealed = true),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      ImageFiltered(
                        imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                        child: Text(_ep.episode.overview, style: text.bodyMedium),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(LucideIcons.eye, size: 18),
                          const SizedBox(width: 6),
                          Text('Tap to reveal', style: text.labelLarge),
                        ],
                      ),
                    ],
                  ),
                ),
              )
            else
              Text(_ep.episode.overview, style: text.bodyMedium?.copyWith(color: Palette.textSoft, height: 1.45)),
            const SizedBox(height: 20),
            if (!out)
              OutlinedButton.icon(
                onPressed: null,
                icon: const Icon(LucideIcons.calendarClock, size: 18),
                label: Text(_airLine(_ep)),
              )
            else if (watched)
              OutlinedButton.icon(
                onPressed: () {
                  library.setEpisodes(title, s, [e], false);
                  showUndoable(context, ref, 'Unmarked ${_ep.code}');
                },
                icon: const Icon(LucideIcons.checkCheck, size: 18, color: Palette.success),
                label: const Text('Watched · tap to undo'),
              )
            else
              FilledButton.icon(
                onPressed: () => markEpisode(context, ref, title, _ep),
                icon: const Icon(LucideIcons.check, size: 18),
                label: const Text('Mark as watched'),
              ),
            const SizedBox(height: 10),
            if (out && !watched && !_editingResume)
              OutlinedButton.icon(
                onPressed: () => _startResume(p),
                icon: const Icon(LucideIcons.timer, size: 18),
                label: Text(resumeHere ? 'Stopped at ${formatClock(r.seconds)}' : 'Stopped partway'),
              ),
            if (_editingResume) ...[
              ResumeEditor(
                seconds: _seconds,
                totalSeconds: _ep.episode.runtime * 60,
                onChanged: (v) => setState(() => _seconds = v),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () {
                  library.saveResume(title, ResumePoint(seconds: _seconds, season: s, episode: e));
                  setState(() => _editingResume = false);
                  showNote(context, 'Saved: ${_ep.code} at ${formatClock(_seconds)}');
                },
                child: const Text('Save where I stopped'),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                TextButton.icon(
                  onPressed: title.previousOf(_ep) == null ? null : () => _go(title.previousOf(_ep)),
                  icon: const Icon(LucideIcons.chevronLeft, size: 18),
                  label: const Text('Previous'),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: title.nextOf(_ep) == null ? null : () => _go(title.nextOf(_ep)),
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(LucideIcons.chevronRight, size: 18),
                  label: const Text('Next'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showMovieResumeSheet(BuildContext context, MediaTitle title) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => MovieResumeSheet(title: title),
    );

class MovieResumeSheet extends ConsumerStatefulWidget {
  const MovieResumeSheet({required this.title, super.key});

  final MediaTitle title;

  @override
  ConsumerState<MovieResumeSheet> createState() => _MovieResumeSheetState();
}

class _MovieResumeSheetState extends ConsumerState<MovieResumeSheet> {
  late int _seconds = ref.read(libraryProvider)[widget.title.id]?.resume?.seconds ?? 0;

  @override
  Widget build(BuildContext context) {
    final title = widget.title;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Where did you stop?', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          ResumeEditor(
            seconds: _seconds,
            totalSeconds: (title.runtime ?? 0) * 60,
            onChanged: (v) => setState(() => _seconds = v),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              ref.read(libraryProvider.notifier).saveResume(title, ResumePoint(seconds: _seconds));
              showNote(context, 'Saved: stopped at ${formatClock(_seconds)}');
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

String _airLine(EpisodeRef ep) {
  final date = ep.episode.airDate ?? ep.season.airDate;
  return date == null ? 'Not out yet' : 'Airs ${formatAirDate(date)}';
}
