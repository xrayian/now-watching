import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/palette.dart';
import '../../state/catalog_providers.dart';
import '../../state/settings_notifier.dart';
import '../../widgets/motion.dart';
import '../../widgets/nav_space.dart';
import '../../widgets/poster_card.dart';
import '../../widgets/states.dart';
import '../../widgets/title_row.dart';
import '../shell/tab_reselect.dart';
import 'search_providers.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final TextEditingController _controller = TextEditingController(
    text: ref.read(searchQueryProvider),
  );
  final _focus = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _setQuery(String value) {
    _controller.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    ref.read(searchQueryProvider.notifier).set(value);
  }

  void _remember() {
    final q = _controller.text.trim();
    if (q.isNotEmpty) ref.read(settingsProvider.notifier).addRecentSearch(q);
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(searchQueryProvider);
    ref.listen(tabReselectProvider, (_, next) {
      if (next.index == 1) _focus.requestFocus();
    });
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _controller,
                focusNode: _focus,
                onChanged: ref.read(searchQueryProvider.notifier).set,
                onSubmitted: (_) => _remember(),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search shows, films and anime',
                  prefixIcon: const Icon(LucideIcons.search, size: 20),
                  suffixIcon: query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear',
                          icon: const Icon(LucideIcons.x, size: 20),
                          onPressed: () {
                            _setQuery('');
                            _focus.requestFocus();
                          },
                        ),
                ),
              ),
            ),
            Expanded(
              child: query.trim().isEmpty
                  ? _Idle(onPick: (q) {
                      _setQuery(q);
                      _focus.unfocus();
                    })
                  : _Results(query: query, onOpen: _remember),
            ),
          ],
        ),
      ),
    );
  }
}

class _Idle extends ConsumerWidget {
  const _Idle({required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recents = ref.watch(settingsProvider.select((s) => s.recentSearches));
    final trending = ref.watch(trendingProvider);
    final text = Theme.of(context).textTheme;
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        if (recents.isNotEmpty) ...[
          const SectionHeading('Recent searches'),
          for (final r in recents)
            ListTile(
              leading: const Icon(LucideIcons.history, size: 20, color: Palette.textMuted),
              title: Text(r),
              onTap: () => onPick(r),
              trailing: IconButton(
                tooltip: 'Remove $r',
                icon: const Icon(LucideIcons.x, size: 18),
                onPressed: () => ref.read(settingsProvider.notifier).removeRecentSearch(r),
              ),
            ),
        ],
        const SectionHeading('Popular right now'),
        ...switch (trending) {
          AsyncData(:final value) => [for (final t in value) TitleRow(title: t)],
          AsyncError() => [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Couldn’t load popular titles.',
                style: text.bodyMedium?.copyWith(color: Palette.textMuted),
              ),
            ),
          ],
          _ => [
            for (var i = 0; i < 5; i++)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 6, 16, 6),
                child: LoadingBox(height: 72),
              ),
          ],
        },
      ],
    );
  }
}

class _Results extends ConsumerWidget {
  const _Results({required this.query, required this.onOpen});

  final String query;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final results = ref.watch(searchResultsProvider(query));
    return AsyncView(
      value: results,
      onRetry: () => ref.invalidate(searchResultsProvider(query)),
      builder: (list) {
        if (list.isEmpty) {
          return MessageState(
            icon: LucideIcons.searchX,
            title: 'No matches for “${query.trim()}”',
            body: 'Check the spelling, or try the original title.',
          );
        }
        return FadeThrough(
          child: ListView.builder(
            key: ValueKey(Object.hashAll(list.map((t) => t.id))),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.only(top: 4, bottom: navClearance(context)),
          itemCount: list.length,
            itemBuilder: (_, i) => TitleRow(title: list[i], onOpen: onOpen),
          ),
        );
      },
    );
  }
}
