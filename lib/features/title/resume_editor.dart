import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../domain/media_title.dart';

class ResumeEditor extends StatelessWidget {
  const ResumeEditor({
    required this.seconds,
    required this.totalSeconds,
    required this.onChanged,
    super.key,
  });

  final int seconds;
  final int totalSeconds;
  final ValueChanged<int> onChanged;

  void _nudge(int delta) => onChanged((seconds + delta).clamp(0, totalSeconds));

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final max = totalSeconds <= 0 ? 1 : totalSeconds;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(formatClock(seconds), style: text.titleMedium?.copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
            const Spacer(),
            Text(formatClock(totalSeconds), style: text.bodySmall?.copyWith(color: Palette.textMuted)),
          ],
        ),
        Slider(
          value: seconds.clamp(0, max).toDouble(),
          max: max.toDouble(),
          label: formatClock(seconds),
          semanticFormatterCallback: (v) => formatClock(v.round()),
          onChanged: (v) => onChanged(v.round()),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size(96, 44)),
              onPressed: () => _nudge(-30),
              icon: const Icon(LucideIcons.rotateCcw, size: 18),
              label: const Text('30s'),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size(96, 44)),
              onPressed: () => _nudge(30),
              icon: const Icon(LucideIcons.rotateCw, size: 18),
              label: const Text('30s'),
            ),
          ],
        ),
      ],
    );
  }
}
