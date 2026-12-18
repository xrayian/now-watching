import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/franchise.dart';
import '../../state/franchise_providers.dart';
import '../../widgets/back_button.dart';
import '../../widgets/choice_chips.dart';
import '../../widgets/motion.dart';
import '../../widgets/states.dart';
import 'franchise_card.dart';

enum FranchiseKind {
  all('All'),
  films('Films'),
  series('Series'),
  anime('Anime'),
  started('Started');

  const FranchiseKind(this.label);

  final String label;

  bool matches(FranchiseStanding s) {
    final f = s.franchise;
    return switch (this) {
      FranchiseKind.all => true,
      FranchiseKind.films => !f.anime && f.films >= f.series,
      FranchiseKind.series => !f.anime && f.series > 0,
      FranchiseKind.anime => f.anime,
      FranchiseKind.started => s.started,
    };
  }
}

class FranchisesScreen extends ConsumerStatefulWidget {
  const FranchisesScreen({super.key});

  @override
  ConsumerState<FranchisesScreen> createState() => _FranchisesScreenState();
}

class _FranchisesScreenState extends ConsumerState<FranchisesScreen> {
  final _controller = TextEditingController();
  var _query = '';
  var _kind = FranchiseKind.all;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static String _fold(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  bool _hit(Franchise f) {
    final q = _fold(_query);
    if (q.isEmpty) return true;
    return _fold(f.name).contains(q) || f.genres.any((g) => _fold(g).contains(q));
  }

  @override
  Widget build(BuildContext context) {
    final standings = ref.watch(franchiseStandingsProvider);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const AppBackButton(),
                Expanded(child: Text('Franchises', style: AppTheme.display(22))),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                controller: _controller,
                onChanged: (v) => setState(() => _query = v),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search franchises or genres',
                  prefixIcon: const Icon(LucideIcons.search, size: 20),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear',
                          icon: const Icon(LucideIcons.x, size: 20),
                          onPressed: () => setState(() {
                            _controller.clear();
                            _query = '';
                          }),
                        ),
                ),
              ),
            ),
            ChoiceRow<FranchiseKind>(
              options: [for (final k in FranchiseKind.values) (k, k.label)],
              selected: _kind,
              onSelected: (k) => setState(() => _kind = k),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: AsyncView(
                value: standings,
                onRetry: () => ref.invalidate(franchiseStandingsProvider),
                builder: (all) {
                  final list = all.where((s) => _kind.matches(s) && _hit(s.franchise)).toList()
                    ..sort((a, b) => b.franchise.popularity.compareTo(a.franchise.popularity));
                  if (list.isEmpty) {
                    return const MessageState(
                      icon: LucideIcons.layers,
                      title: 'No franchises match',
                      body: 'Try another name or filter.',
                    );
                  }
                  return ListView.separated(
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + MediaQuery.paddingOf(context).bottom),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) => FadeSlideIn(
                      key: ValueKey(list[i].franchise.id),
                      delay: Duration(milliseconds: 25 * i.clamp(0, 8)),
                      offset: 8,
                      child: FranchiseCard(
                        franchise: list[i].franchise,
                        height: 128,
                        rank: list[i].franchise.rank,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
