import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/media_title.dart';
import '../../domain/person.dart';
import '../../state/library_notifier.dart';
import '../../state/people_providers.dart';
import '../../state/settings_notifier.dart';
import '../../widgets/motion.dart';
import '../../widgets/poster_card.dart';
import 'home_providers.dart';

class FanRow {
  const FanRow({required this.person, required this.titles});

  final FollowedPerson person;
  final List<MediaTitle> titles;
}

final fanRowsProvider = FutureProvider<List<FanRow>>((ref) async {
  final fans = ref.watch(settingsProvider.select((s) => s.fans));
  final dismissed = ref.watch(settingsProvider.select((s) => s.dismissed));
  final owned = ref.watch(libraryProvider.select((s) => s.entries.keys.toSet()));
  Future<Person?> load(FollowedPerson fan) async {
    try {
      return await ref.watch(personProvider(fan.id).future);
    } on Exception {
      return null;
    }
  }

  final found = await Future.wait([for (final fan in fans.take(5)) load(fan)]);
  final used = {...owned, ...dismissed};
  final rows = <FanRow>[];
  for (final (i, person) in found.indexed) {
    if (person == null) continue;
    final titles = fanPicks(person, skip: used);
    if (titles.length < 3) continue;
    used.addAll(titles.map((t) => t.id));
    rows.add(FanRow(person: fans[i], titles: titles));
  }
  return rows;
});

class FanRows extends ConsumerWidget {
  const FanRows({required this.filter, super.key});

  final HomeFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref.watch(fanRowsProvider).value ?? const <FanRow>[];
    final shown = [
      for (final row in rows)
        if (row.titles.where(filter.matches).toList() case final titles when titles.length >= 3)
          (row.person.fanReason, titles),
    ].take(3);
    if (shown.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (heading, titles) in shown)
          FadeSlideIn(child: PosterRow(heading: heading, titles: titles)),
      ],
    );
  }
}
