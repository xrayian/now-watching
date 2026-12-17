import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/media_title.dart';
import '../domain/progress.dart';
import '../state/library_notifier.dart';

void _show(BuildContext context, SnackBar bar) {
  final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
  final controller = messenger.showSnackBar(bar);
  var closed = false;
  unawaited(controller.closed.then((_) => closed = true));
  Timer(bar.duration + const Duration(milliseconds: 400), () {
    if (!closed && messenger.mounted) messenger.hideCurrentSnackBar();
  });
}

void showNote(BuildContext context, String message) {
  _show(
    context,
    SnackBar(
      content: Text(message),
      duration: const Duration(seconds: 3),
      persist: false,
    ),
  );
}

void showUndoable(BuildContext context, WidgetRef ref, String message) {
  final library = ref.read(libraryProvider.notifier);
  final token = library.undoToken;
  HapticFeedback.lightImpact();
  _show(
    context,
    SnackBar(
      content: Text(message),
      duration: const Duration(seconds: 4),
      persist: false,
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () => library.undo(token: token),
      ),
    ),
  );
}

void showAction(BuildContext context, String message, String label, VoidCallback onPressed) {
  HapticFeedback.lightImpact();
  _show(
    context,
    SnackBar(
      content: Text(message),
      duration: const Duration(seconds: 4),
      persist: false,
      action: SnackBarAction(label: label, onPressed: onPressed),
    ),
  );
}

void markNextStep(BuildContext context, WidgetRef ref, MediaTitle title) {
  final library = ref.read(libraryProvider.notifier);
  if (title.isMovie) {
    library.setMovieWatched(title, true);
    showUndoable(context, ref, 'Marked ${title.label} as watched');
    return;
  }
  final next = library.markNext(title);
  if (next == null) return;
  showUndoable(context, ref, 'Marked ${next.code} of ${title.label} as watched');
}

void togglePlanned(BuildContext context, WidgetRef ref, MediaTitle title) {
  HapticFeedback.selectionClick();
  final now = ref.read(libraryProvider.notifier).toggleSaved(title.id);
  showNote(
    context,
    now ? 'Added ${title.label} to Plan to watch' : 'Removed ${title.label} from Plan to watch',
  );
}
