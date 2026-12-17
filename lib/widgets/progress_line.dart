import 'package:material_ui/material_ui.dart';

import '../app/palette.dart';

class ProgressLine extends StatelessWidget {
  const ProgressLine({
    required this.value,
    this.height = 3,
    this.track = const Color(0x38FFFFFF),
    super.key,
  });

  final double value;
  final double height;
  final Color track;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: track),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: value.clamp(0, 1).toDouble(),
              child: const ColoredBox(color: Palette.accent),
            ),
          ],
        ),
      ),
    );
  }
}

class SegmentedProgress extends StatelessWidget {
  const SegmentedProgress({required this.done, super.key});

  final List<bool> done;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < done.length; i++) ...[
          if (i > 0) const SizedBox(width: 2),
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: done[i] ? Palette.accent : const Color(0x38FFFFFF),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
