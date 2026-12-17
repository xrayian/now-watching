import 'package:material_ui/material_ui.dart';

import '../app/palette.dart';
import 'motion.dart';

class ProgressLine extends StatelessWidget {
  const ProgressLine({
    required this.value,
    this.height = 3,
    this.track = Palette.track,
    this.radius,
    super.key,
  });

  final double value;
  final double height;
  final Color track;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final target = value.clamp(0, 1).toDouble();
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius ?? height),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: track),
            TweenAnimationBuilder<double>(
              tween: Tween(end: target),
              duration: Motion.of(context, const Duration(milliseconds: 500)),
              curve: Motion.decelerate,
              builder: (_, v, _) => FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: v,
                child: const ColoredBox(color: Palette.accent),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SegmentedProgress extends StatelessWidget {
  const SegmentedProgress({required this.done, this.height = 4, super.key});

  final List<bool> done;
  final double height;

  @override
  Widget build(BuildContext context) {
    final duration = Motion.of(context, Motion.medium);
    return Row(
      children: [
        for (var i = 0; i < done.length; i++) ...[
          if (i > 0) const SizedBox(width: 2),
          Expanded(
            child: AnimatedContainer(
              duration: duration,
              curve: Motion.decelerate,
              height: height,
              decoration: BoxDecoration(
                color: done[i] ? Palette.accent : Palette.track,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
