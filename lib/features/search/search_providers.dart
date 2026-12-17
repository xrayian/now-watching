import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/media_title.dart';
import '../../state/core_providers.dart';

final searchQueryProvider = NotifierProvider<SearchQuery, String>(SearchQuery.new);

class SearchQuery extends Notifier<String> {
  @override
  String build() => '';

  void set(String value) => state = value;
}

final searchResultsProvider = FutureProvider.autoDispose.family<List<MediaTitle>, String>((
  ref,
  query,
) async {
  final q = query.trim();
  if (q.isEmpty) return const [];
  await Future<void>.delayed(const Duration(milliseconds: 280));
  if (!ref.mounted) return const [];
  return ref.read(catalogRepositoryProvider).search(q);
});
