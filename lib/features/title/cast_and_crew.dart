import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../domain/media_title.dart';
import '../../domain/person.dart';
import '../../state/people_providers.dart';
import '../../widgets/motion.dart';
import '../../widgets/person_photo.dart';
import '../../widgets/poster_card.dart';

class CastAndCrew extends ConsumerWidget {
  const CastAndCrew({required this.title, super.key});

  final MediaTitle title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final credits = ref.watch(titleCreditsProvider(title.id));
    final people = credits.value;
    if (people == null && credits.isLoading) return const SizedBox.shrink();
    if (people == null || people.isEmpty) return _PlainCredits(title: title);
    return FadeSlideIn(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeading('Cast and crew', top: 20, size: 16),
          SizedBox(
            height: _rowHeight(MediaQuery.textScalerOf(context)),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: people.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, i) => _PersonTile(person: people[i]),
            ),
          ),
        ],
      ),
    );
  }
}

double _rowHeight(TextScaler scaler) => 84 + scaler.scale(12) * 2.5 + scaler.scale(11) * 1.3;

class _PersonTile extends StatelessWidget {
  const _PersonTile({required this.person});

  final CreditPerson person;

  @override
  Widget build(BuildContext context) {
    final leads = person.role != CreditRole.cast;
    return Semantics(
      button: true,
      label: person.part.isEmpty ? person.name : '${person.name}, ${person.part}',
      excludeSemantics: true,
      child: Pressable(
        onTap: () => context.push('/person/${person.id}'),
        child: SizedBox(
          width: 80,
          child: Column(
            children: [
              PersonPhoto(name: person.name, url: person.photo),
              const SizedBox(height: 8),
              Text(
                person.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, height: 1.25, color: Palette.text),
              ),
              if (person.part.isNotEmpty)
                Text(
                  person.part,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.3,
                    color: leads ? Palette.accentSoft : Palette.textMuted,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlainCredits extends StatelessWidget {
  const _PlainCredits({required this.title});

  final MediaTitle title;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(color: Palette.textMuted);
    final lines = [
      if (title.credit case final credit?) '${title.creditLabel ?? 'By'}: $credit',
      if (title.cast.isNotEmpty) 'Starring: ${title.cast.take(3).join(', ')}',
    ];
    if (lines.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [for (final line in lines) Text(line, style: style)],
      ),
    );
  }
}
