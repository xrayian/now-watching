import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/palette.dart';
import '../app/theme.dart';
import '../domain/media_title.dart';
import '../state/catalog_providers.dart';
import '../state/core_providers.dart';
import 'cached_image.dart';

class PosterArt extends ConsumerWidget {
  const PosterArt({
    required this.title,
    this.angle = 155,
    this.useBackdrop = false,
    this.showName = true,
    this.scrim = true,
    this.radius = 6,
    super.key,
  });

  final MediaTitle title;
  final double angle;
  final bool useBackdrop;
  final bool showName;
  final bool scrim;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    var poster = title.posterPath;
    var backdrop = title.backdropPath;
    var waiting = false;
    if (poster == null &&
        backdrop == null &&
        ref.watch(catalogRepositoryProvider.select((c) => c.usesTmdb))) {
      final art = ref.watch(titleArtProvider(title.id));
      poster = art.value?.poster;
      backdrop = art.value?.backdrop;
      waiting = art.isLoading;
    }
    final url = useBackdrop ? (backdrop ?? poster) : (poster ?? backdrop);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        fit: StackFit.expand,
        children: [
          GradientArt(colors: title.palette, angle: angle),
          if (url != null) NetImage(url: url),
          if (scrim)
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0.55, 1],
                  colors: [Palette.scrimTop, Color(0x99000000)],
                ),
              ),
            ),
          if (showName && url == null && !waiting)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Text(
                  title.label,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.display(14, height: 1.15),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class NetImage extends StatelessWidget {
  const NetImage({required this.url, this.fit = BoxFit.cover, super.key});

  final String url;
  final BoxFit fit;

  static final _tmdb = RegExp(r'^(https://image\.tmdb\.org/t/p/)(w\d+|original)(/.+)$');

  static const _posterSizes = [185, 342, 500, 780];
  static const _wideSizes = [300, 780, 1280];
  static const _stillSizes = [185, 300];

  static (String, int?) sized(String url, double width, double height) {
    final m = _tmdb.firstMatch(url);
    if (m == null || !width.isFinite || width <= 0) return (url, null);
    final poster = m[2] == 'w342';
    final aspect = poster ? 2 / 3 : 16 / 9;
    final need = height.isFinite ? (width > height * aspect ? width : height * aspect) : width;
    final sizes = switch (m[2]) {
      'w342' => _posterSizes,
      'w300' => _stillSizes,
      _ => _wideSizes,
    };
    final pick = sizes.where((s) => s >= need * 1.25).firstOrNull ??
        sizes.where((s) => s >= need).firstOrNull;
    final size = pick == null ? 'original' : 'w$pick';
    return ('${m[1]}$size${m[3]}', need.ceil());
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        final (src, decode) = sized(url, box.maxWidth * ratio, box.maxHeight * ratio);
        final ImageProvider provider = decode == null
            ? DiskCachedImage(src)
            : ResizeImage(DiskCachedImage(src), width: decode, policy: ResizeImagePolicy.fit);
        return Image(
          image: provider,
          fit: fit,
          width: box.maxWidth.isFinite ? box.maxWidth : null,
          height: box.maxHeight.isFinite ? box.maxHeight : null,
          filterQuality: FilterQuality.medium,
          gaplessPlayback: true,
          frameBuilder: (_, child, frame, sync) {
            if (sync || still) return child;
            return AnimatedOpacity(
              opacity: frame == null ? 0 : 1,
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              child: child,
            );
          },
          errorBuilder: (_, _, _) => const SizedBox.shrink(),
        );
      },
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
