import 'package:flutter/painting.dart';

enum MediaKind { series, movie }

class Episode {
  const Episode({
    required this.number,
    required this.title,
    required this.runtime,
    required this.overview,
    this.still,
  });

  factory Episode.fromJson(Map<String, dynamic> json) => Episode(
    number: json['number'] as int,
    title: json['title'] as String,
    runtime: (json['runtime'] as int?) ?? 0,
    overview: (json['overview'] as String?) ?? '',
    still: json['still'] as String?,
  );

  final int number;
  final String title;
  final int runtime;
  final String overview;
  final String? still;
}

class Season {
  const Season({
    required this.number,
    required this.name,
    required this.episodes,
  });

  factory Season.fromJson(Map<String, dynamic> json) => Season(
    number: json['number'] as int,
    name: json['name'] as String,
    episodes: [
      for (final e in json['episodes'] as List<dynamic>)
        Episode.fromJson(e as Map<String, dynamic>),
    ],
  );

  final int number;
  final String name;
  final List<Episode> episodes;
}

class MediaTitle {
  const MediaTitle({
    required this.id,
    required this.kind,
    required this.name,
    required this.year,
    required this.overview,
    required this.palette,
    this.anime = false,
    this.shortName,
    this.rating,
    this.genres = const [],
    this.network,
    this.creditLabel,
    this.credit,
    this.cast = const [],
    this.similar = const [],
    this.note,
    this.runtime,
    this.seasons = const [],
    this.posterPath,
    this.backdropPath,
  });

  factory MediaTitle.fromJson(Map<String, dynamic> json) => MediaTitle(
    id: json['id'] as String,
    kind: json['kind'] == 'series' ? MediaKind.series : MediaKind.movie,
    anime: (json['anime'] as bool?) ?? false,
    name: json['name'] as String,
    shortName: json['shortName'] as String?,
    year: json['year'] as String,
    rating: json['rating'] as String?,
    genres: [for (final g in (json['genres'] as List<dynamic>?) ?? []) '$g'],
    network: json['network'] as String?,
    creditLabel: json['creditLabel'] as String?,
    credit: json['credit'] as String?,
    cast: [for (final c in (json['cast'] as List<dynamic>?) ?? []) '$c'],
    overview: json['overview'] as String,
    palette: parsePalette(json['palette'] as List<dynamic>?),
    similar: [for (final s in (json['similar'] as List<dynamic>?) ?? []) '$s'],
    note: json['note'] as String?,
    runtime: json['runtime'] as int?,
    seasons: [
      for (final s in (json['seasons'] as List<dynamic>?) ?? [])
        Season.fromJson(s as Map<String, dynamic>),
    ],
  );

  final String id;
  final MediaKind kind;
  final bool anime;
  final String name;
  final String? shortName;
  final String year;
  final String? rating;
  final List<String> genres;
  final String? network;
  final String? creditLabel;
  final String? credit;
  final List<String> cast;
  final String overview;
  final List<Color> palette;
  final List<String> similar;
  final String? note;
  final int? runtime;
  final List<Season> seasons;
  final String? posterPath;
  final String? backdropPath;

  bool get isSeries => kind == MediaKind.series;
  bool get isMovie => kind == MediaKind.movie;
  String get label => shortName ?? name;
  int get episodeCount =>
      seasons.fold(0, (sum, season) => sum + season.episodes.length);

  String get kindLabel => switch ((anime, kind)) {
    (true, MediaKind.series) => 'Anime series',
    (true, MediaKind.movie) => 'Anime film',
    (false, MediaKind.series) => 'Series',
    (false, MediaKind.movie) => 'Film',
  };

  String get lengthLabel => isSeries
      ? '${seasons.length} ${seasons.length == 1 ? 'season' : 'seasons'}'
      : formatRuntime(runtime ?? 0);

  static List<Color> parsePalette(List<dynamic>? raw) {
    if (raw == null || raw.length < 2) return fallbackPalette;
    return [for (final hex in raw) Color(int.parse('$hex', radix: 16))];
  }

  static List<Color> paletteFor(String seed) {
    final hash = seed.codeUnits.fold(7, (h, c) => (h * 31 + c) & 0x7fffffff);
    final hue = (hash % 360).toDouble();
    return [
      HSLColor.fromAHSL(1, hue, 0.5, 0.32).toColor(),
      HSLColor.fromAHSL(1, hue, 0.55, 0.07).toColor(),
    ];
  }

  static const fallbackPalette = [Color(0xFF3A3A3A), Color(0xFF0D0D0D)];
}

String formatRuntime(int minutes) {
  if (minutes < 60) return '${minutes}m';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return m == 0 ? '${h}h' : '${h}h ${m}m';
}

String formatClock(int seconds) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  final ss = s.toString().padLeft(2, '0');
  if (h > 0) return '$h:${m.toString().padLeft(2, '0')}:$ss';
  return '$m:$ss';
}
