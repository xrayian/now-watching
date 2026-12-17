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
  });

  factory Franchise.fromJson(Map<String, dynamic> json) => Franchise(
    id: json['id'] as String,
    name: json['name'] as String,
    subtitle: (json['subtitle'] as String?) ?? '',
    palette: MediaTitle.parsePalette(json['palette'] as List<dynamic>?),
    items: [for (final i in json['items'] as List<dynamic>) '$i'],
    storyOrder: [for (final i in (json['storyOrder'] as List<dynamic>?) ?? []) '$i'],
    phases: [
      for (final p in (json['phases'] as List<dynamic>?) ?? [])
        FranchisePhase.fromJson(p as Map<String, dynamic>),
    ],
  );

  final String id;
  final String name;
  final String subtitle;
  final List<Color> palette;
  final List<String> items;
  final List<String> storyOrder;
  final List<FranchisePhase> phases;

  bool get hasStoryOrder => storyOrder.isNotEmpty;

  List<String> phaseItems(FranchisePhase phase) =>
      items.sublist(phase.from - 1, phase.to.clamp(phase.from, items.length));
}
