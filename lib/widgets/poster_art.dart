import 'package:material_ui/material_ui.dart';

import '../app/palette.dart';
import '../domain/media_title.dart';

class PosterArt extends StatelessWidget {
  const PosterArt({
    required this.title,
    this.angle = 155,
    this.useBackdrop = false,
    this.showName = true,
    this.scrim = true,
    this.radius = 4,
    super.key,
  });

  final MediaTitle title;
  final double angle;
  final bool useBackdrop;
  final bool showName;
  final bool scrim;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final url = useBackdrop
        ? (title.backdropPath ?? title.posterPath)
        : title.posterPath;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        fit: StackFit.expand,
        children: [
          GradientArt(colors: title.palette, angle: angle),
          if (url != null)
            Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          if (scrim)
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.38, 1],
                  colors: [Palette.scrimTop, Palette.scrimBottom],
                ),
              ),
            ),
          if (showName && url == null)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Text(
                  title.label,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class GradientArt extends StatelessWidget {
  const GradientArt({required this.colors, this.angle = 155, super.key});

  final List<Color> colors;
  final double angle;

  @override
  Widget build(BuildContext context) {
    final radians = (angle - 90) * 3.141592653589793 / 180;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          transform: GradientRotation(radians),
        ),
      ),
    );
  }
}
