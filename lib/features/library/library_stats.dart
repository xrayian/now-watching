import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../app/theme.dart';
import '../../widgets/motion.dart';

class LibraryStats extends StatelessWidget {
  const LibraryStats({
    required this.titles,
    required this.episodes,
    required this.hours,
    super.key,
  });

  final int titles;
  final int episodes;
  final int hours;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Palette.glassBorder),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(Palette.accent.withAlpha(0x2E), Palette.surface),
            Palette.surface,
            Palette.surface,
          ],
          stops: const [0, 0.55, 1],
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: IntrinsicHeight(
        child: Row(
          children: [
            _Figure(icon: LucideIcons.clapperboard, value: titles, label: titles == 1 ? 'Title' : 'Titles'),
            const _Rule(),
            _Figure(icon: LucideIcons.listVideo, value: episodes, label: episodes == 1 ? 'Episode' : 'Episodes'),
            const _Rule(),
            _Figure(icon: LucideIcons.timer, value: hours, label: hours == 1 ? 'Hour' : 'Hours'),
          ],
        ),
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule();

  @override
  Widget build(BuildContext context) {
    return const VerticalDivider(width: 1, thickness: 1, indent: 4, endIndent: 4, color: Palette.outline);
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.icon, required this.value, required this.label});

  final IconData icon;
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        label: '$value $label',
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 16, color: Palette.accent),
              const SizedBox(height: 10),
              TweenAnimationBuilder<double>(
                tween: Tween(end: value.toDouble()),
                duration: Motion.of(context, const Duration(milliseconds: 800)),
                curve: Motion.decelerate,
                builder: (_, v, _) => FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(_compact(v.round()), maxLines: 1, style: AppTheme.display(26)),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: Palette.textSecondary, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _compact(int n) {
  if (n < 10000) return '$n';
  final k = n / 1000;
  return k >= 100 ? '${k.round()}k' : '${k.toStringAsFixed(1)}k';
}
