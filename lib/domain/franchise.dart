import 'package:flutter/painting.dart';

import 'media_title.dart';

class FranchisePhase {
  const FranchisePhase({
    required this.name,
    required this.from,
    required this.to,
  });

  factory FranchisePhase.fromJson(Map<String, dynamic> json) => FranchisePhase(
    name: json['name'] as String,
    from: json['from'] as int,
    to: json['to'] as int,
  );

  final String name;
  final int from;
  final int to;
}

class Franchise {
  const Franchise({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.palette,
    required this.items,
    this.storyOrder = const [],
    this.phases = const [],
    this.popularity = 0,
    this.rank,
    this.genres = const [],
    this.poster,
    this.backdrop,
    this.anime = false,
    this.years = '',
  });

  factory Franchise.fromJson(Map<String, dynamic> json) => Franchise(
    id: json['id'] as String,
    name: json['name'] as String,
    subtitle: (json['subtitle'] as String?) ?? '',
    palette: json['palette'] is List
        ? MediaTitle.parsePalette(json['palette'] as List<dynamic>)
        : defaultPalette,
    items: [for (final i in json['items'] as List<dynamic>) '$i'],
    storyOrder: [for (final i in (json['storyOrder'] as List<dynamic>?) ?? []) '$i'],
    phases: [
      for (final p in (json['phases'] as List<dynamic>?) ?? [])
        FranchisePhase.fromJson(p as Map<String, dynamic>),
    ],
    popularity: (json['popularity'] as num?)?.toDouble() ?? 0,
    rank: json['rank'] as int?,
    genres: [for (final g in (json['genres'] as List<dynamic>?) ?? []) '$g'],
    poster: json['poster'] as String?,
    backdrop: json['backdrop'] as String?,
    anime: (json['anime'] as bool?) ?? false,
    years: (json['years'] as String?) ?? '',
  );

  static const defaultPalette = [Color(0xFF3A2A24), Color(0xFF0E0B0A)];

  final String id;
  final String name;
  final String subtitle;
  final List<Color> palette;
  final List<String> items;
  final List<String> storyOrder;
  final List<FranchisePhase> phases;
  final double popularity;
  final int? rank;
  final List<String> genres;
  final String? poster;
  final String? backdrop;
  final bool anime;
  final String years;

  int get films => items.where((i) => i.startsWith('movie:')).length;
  int get series => items.length - films;

  Franchise mergedWith(Franchise curated) {
    bool prefix(List<String> list) {
      if (list.length > items.length) return false;
      for (var i = 0; i < list.length; i++) {
        if (items[i] != list[i]) return false;
      }
      return true;
    }

    return Franchise(
      id: id,
      name: name,
      subtitle: subtitle.isEmpty ? curated.subtitle : subtitle,
      palette: curated.palette,
      items: items,
      storyOrder: curated.hasStoryOrder
          ? [...curated.storyOrder.where(items.contains), ...items.where((i) => !curated.storyOrder.contains(i))]
          : storyOrder,
      phases: prefix(curated.items) ? curated.phases : phases,
      popularity: popularity,
      rank: rank,
      genres: genres,
      poster: poster,
      backdrop: backdrop,
      anime: anime || curated.anime,
      years: years,
    );
  }

  bool get hasStoryOrder => storyOrder.isNotEmpty;

  List<String> phaseItems(FranchisePhase phase) =>
      items.sublist(phase.from - 1, phase.to.clamp(phase.from, items.length));
}
