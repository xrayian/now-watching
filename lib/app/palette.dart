import 'package:material_ui/material_ui.dart';

abstract final class Palette {
  static const black = Color(0xFF000000);
  static const background = Color(0xFF141414);
  static const surface = Color(0xFF1F1F1F);
  static const surfaceHigh = Color(0xFF262626);
  static const surfaceRaised = Color(0xFF2A2A2A);
  static const outline = Color(0xFF333333);
  static const outlineStrong = Color(0xFF4D4D4D);
  static const text = Color(0xFFFFFFFF);
  static const textSoft = Color(0xFFE5E5E5);
  static const textSecondary = Color(0xFFB3B3B3);
  static const textMuted = Color(0xFFA3A3A3);
  static const textFaint = Color(0xFF8C8C8C);
  static const chipLight = Color(0xFFF2F2F2);
  static const brand = Color(0xFF3D8BFF);
  static AccentScheme _scheme = AccentScheme.all.first;
  static AccentScheme get scheme => _scheme;
  static void use(AccentScheme scheme) => _scheme = scheme;
  static Color get accent => _scheme.accent;
  static Color get accentSoft => _scheme.soft;
  static Color get accentDeep => _scheme.deep;
  static Color get accentGlow => _scheme.accent.withAlpha(0x29);
  static Color get accentInk => _scheme.ink;
  static const success = Color(0xFF8FDA78);
  static const danger = Color(0xFFFF9B8C);
  static const scrimTop = Color(0x00000000);
  static const scrimBottom = Color(0xE6000000);
  static const track = Color(0x38FFFFFF);
  static const glass = Color(0xD9161616);
  static const glassBorder = Color(0x14FFFFFF);
}

class AccentScheme {
  const AccentScheme(this.id, this.name, this.accent, this.soft, this.deep, this.ink);

  final String id;
  final String name;
  final Color accent;
  final Color soft;
  final Color deep;
  final Color ink;

  static const all = [
    AccentScheme('mud', 'Burnt mud', Color(0xFFC0583A), Color(0xFFE59A80), Color(0xFF6E2A16), Color(0xFFFFF1E6)),
    AccentScheme('grass', 'Grass', Color(0xFF6BCB55), Color(0xFFA8E293), Color(0xFF2F6B24), Color(0xFF0B1A06)),
    AccentScheme('mint', 'Mint', Color(0xFF3DD6C0), Color(0xFF9BEDE1), Color(0xFF136B60), Color(0xFF04201C)),
    AccentScheme('sky', 'Sky', Color(0xFF4DA3FF), Color(0xFFA6CFFF), Color(0xFF1A4F8A), Color(0xFF04172E)),
    AccentScheme('violet', 'Violet', Color(0xFFA78BFA), Color(0xFFD4C6FD), Color(0xFF4C3A9E), Color(0xFF160D33)),
    AccentScheme('rose', 'Rose', Color(0xFFF472B6), Color(0xFFF9B9DA), Color(0xFF8A2A5E), Color(0xFF2E0919)),
    AccentScheme('coral', 'Coral', Color(0xFFFF7A59), Color(0xFFFFB9A6), Color(0xFF8F3420), Color(0xFF2E0D05)),
    AccentScheme('amber', 'Amber', Color(0xFFF5B83D), Color(0xFFFADB9B), Color(0xFF8A5F12), Color(0xFF2B1C02)),
    AccentScheme('crimson', 'Crimson', Color(0xFFEF4C55), Color(0xFFF7A9AD), Color(0xFF7F1D22), Color(0xFF2A0608)),
  ];

  static AccentScheme byId(String id) {
    for (final s in all) {
      if (s.id == id) return s;
    }
    return all.first;
  }
}
