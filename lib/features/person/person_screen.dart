import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../app/theme.dart';
import '../../domain/person.dart';
import '../../domain/progress.dart';
import '../../state/library_notifier.dart';
import '../../state/people_providers.dart';
import '../../state/settings_notifier.dart';
import '../../widgets/back_button.dart';
import '../../widgets/feedback.dart';
import '../../widgets/motion.dart';
import '../../widgets/person_photo.dart';
import '../../widgets/poster_card.dart';
import '../../widgets/states.dart';

class PersonScreen extends ConsumerWidget {
  const PersonScreen({required this.id, super.key});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final person = ref.watch(personProvider(id));
    if (person.value case final p?) return Scaffold(body: _PersonBody(person: p));
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppBackButton(),
            Expanded(
              child: person.hasError
                  ? ErrorState(onRetry: () => ref.invalidate(personProvider(id)))
                  : person.isLoading
                  ? const Padding(
                      padding: EdgeInsets.all(16),
                      child: LoadingBox(height: 240, radius: 8),
                    )
                  : const MessageState(
                      icon: LucideIcons.userX,
                      title: 'This person isn’t available',
                      body: 'Cast and crew pages need the online catalogue.',
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonBody extends ConsumerWidget {
  const _PersonBody({required this.person});

  final Person person;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final works = person.popularWorks();
    final library = ref.watch(libraryProvider.select((s) => s.entries));
    final seen = works.where((w) => w.title.isWatched(library[w.title.id])).length;
    final top = MediaQuery.paddingOf(context).top;
    final scaler = MediaQuery.textScalerOf(context);
    final cellWidth = (MediaQuery.sizeOf(context).width - 48) / 3;
    final cellHeight = cellWidth * 158 / 108 + 4 + scaler.scale(11) * 1.3 + 2;
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(top: top + 4, left: 4),
            child: const Align(alignment: Alignment.centerLeft, child: AppBackButton()),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          sliver: SliverList.list(
            children: [
              _Header(person: person),
              const SizedBox(height: 16),
              _FanButton(person: person),
              if (person.biography.isNotEmpty) ...[
                const SizedBox(height: 16),
                _Biography(text: person.biography),
              ],
            ],
          ),
        ),
        SliverToBoxAdapter(
          child: SectionHeading(
            'Popular works',
            size: 16,
            trailing: works.isEmpty
                ? null
                : Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Text(
                      'Seen $seen of ${works.length}',
                      style: const TextStyle(fontSize: 12, color: Palette.textMuted),
                    ),
                  ),
          ),
        ),
        if (works.isEmpty)
          const SliverToBoxAdapter(
            child: MessageState(
              icon: LucideIcons.clapperboard,
              title: 'No works listed yet',
              body: 'Their films and series appear here once the catalogue has them.',
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisExtent: cellHeight,
                mainAxisSpacing: 12,
                crossAxisSpacing: 8,
              ),
              itemCount: works.length,
              itemBuilder: (_, i) => _WorkCell(work: works[i]),
            ),
          ),
        SliverToBoxAdapter(child: SizedBox(height: 32 + MediaQuery.paddingOf(context).bottom)),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.person});

  final Person person;

  @override
  Widget build(BuildContext context) {
    final life = person.lifeLabel;
    return Row(
      children: [
        PersonPhoto(name: person.name, url: person.photo, size: 104),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(person.name, style: AppTheme.display(26, spacing: -0.26)),
              const SizedBox(height: 6),
              Text(
                person.knownFor,
                style: const TextStyle(fontSize: 13, color: Palette.textSecondary),
              ),
              if (life.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  life,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: Palette.textMuted),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _FanButton extends ConsumerWidget {
  const _FanButton({required this.person});

  final Person person;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fan = ref.watch(settingsProvider.select((s) => s.isFanOf(person.id)));
    final settings = ref.read(settingsProvider.notifier);
    final short = FollowedPerson.of(person).shortName;
    if (fan) {
      return OutlinedButton.icon(
        onPressed: () {
          settings.stopBeingFan(person.id);
          showNote(context, 'You’re no longer following ${person.name}');
        },
        icon: Icon(LucideIcons.heart, size: 18, color: Palette.accent),
        label: const Text('You’re a fan'),
      );
    }
    return FilledButton.icon(
      onPressed: () {
        settings.becomeFan(FollowedPerson.of(person));
        showNote(context, 'Home will suggest more from $short');
      },
      icon: const Icon(LucideIcons.heart, size: 18),
      label: const Text('Become a fan'),
    );
  }
}

class _WorkCell extends StatelessWidget {
  const _WorkCell({required this.work});

  final PersonWork work;

  @override
  Widget build(BuildContext context) {
    final caption = [
      if (work.title.year.isNotEmpty) work.title.year.split(' ').first,
      if (work.role.isNotEmpty) work.role,
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: PosterCard(title: work.title, width: null, height: null)),
        const SizedBox(height: 4),
        Text(
          caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, height: 1.3, color: Palette.textMuted),
        ),
      ],
    );
  }
}

class _Biography extends StatefulWidget {
  const _Biography({required this.text});

  final String text;

  @override
  State<_Biography> createState() => _BiographyState();
}

class _BiographyState extends State<_Biography> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(color: Palette.textSoft, height: 1.5);
    return LayoutBuilder(
      builder: (context, box) {
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: style),
          maxLines: 4,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: box.maxWidth);
        final long = painter.didExceedMaxLines;
        painter.dispose();
        return GestureDetector(
          onTap: long ? () => setState(() => _open = !_open) : null,
          child: AnimatedSize(
            duration: Motion.of(context, Motion.medium),
            curve: Motion.standard,
            alignment: Alignment.topCenter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.text,
                  maxLines: _open ? null : 4,
                  overflow: _open ? null : TextOverflow.ellipsis,
                  style: style,
                ),
                if (long)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      _open ? 'Less' : 'More',
                      style: const TextStyle(fontWeight: FontWeight.w700, color: Palette.text),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
