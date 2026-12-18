class AppUpdate {
  const AppUpdate({
    required this.version,
    required this.notes,
    required this.downloadUrl,
    required this.pageUrl,
    this.publishedAt,
  });

  final String version;
  final String notes;
  final String downloadUrl;
  final String pageUrl;
  final DateTime? publishedAt;
}

class SemVer implements Comparable<SemVer> {
  const SemVer(this.core, [this.preRelease = const []]);

  final List<int> core;
  final List<String> preRelease;

  static final _pattern = RegExp(r'^[vV]?(\d+(?:\.\d+)*)(?:-([0-9A-Za-z.-]+))?(?:\+.*)?$');

  static SemVer? tryParse(String input) {
    final match = _pattern.firstMatch(input.trim());
    if (match == null) return null;
    final core = match.group(1)!.split('.').map((part) => int.tryParse(part) ?? 0).toList();
    final pre = match.group(2);
    return SemVer(core, pre == null ? const [] : pre.split('.'));
  }

  @override
  int compareTo(SemVer other) {
    final length = core.length > other.core.length ? core.length : other.core.length;
    for (var i = 0; i < length; i++) {
      final a = i < core.length ? core[i] : 0;
      final b = i < other.core.length ? other.core[i] : 0;
      if (a != b) return a.compareTo(b);
    }
    if (preRelease.isEmpty || other.preRelease.isEmpty) {
      return other.preRelease.length.sign - preRelease.length.sign;
    }
    for (var i = 0; i < preRelease.length && i < other.preRelease.length; i++) {
      final order = _compareIdentifier(preRelease[i], other.preRelease[i]);
      if (order != 0) return order;
    }
    return preRelease.length.compareTo(other.preRelease.length);
  }

  static int _compareIdentifier(String a, String b) {
    final x = int.tryParse(a);
    final y = int.tryParse(b);
    if (x != null && y != null) return x.compareTo(y);
    if (x != null) return -1;
    if (y != null) return 1;
    return a.compareTo(b);
  }
}

bool isNewerVersion(String candidate, String current) {
  final a = SemVer.tryParse(candidate);
  final b = SemVer.tryParse(current);
  return a != null && b != null && a.compareTo(b) > 0;
}
