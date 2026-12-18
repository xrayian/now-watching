import 'package:material_ui/material_ui.dart';

import '../app/palette.dart';
import 'cached_image.dart';

class PersonPhoto extends StatelessWidget {
  const PersonPhoto({required this.name, required this.url, this.size = 72, super.key});

  final String name;
  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initials = _initials(name);
    final fallback = ColoredBox(
      color: Palette.surfaceHigh,
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            fontSize: size * 0.32,
            fontWeight: FontWeight.w700,
            color: Palette.textSecondary,
          ),
        ),
      ),
    );
    final link = url;
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: link == null
            ? fallback
            : Image(
                image: DiskCachedImage(link),
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
  }

  static String _initials(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return '?';
    final first = words.first.characters.first;
    final last = words.length > 1 ? words.last.characters.first : '';
    return '$first$last'.toUpperCase();
  }
}
