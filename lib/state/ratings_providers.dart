import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/env.dart';
import '../data/sources/ratings_source.dart';
import '../domain/review_scores.dart';
import 'catalog_providers.dart';

final ratingsSourceProvider = Provider<RatingsSource>(
  (ref) => RatingsSource(
    omdbKey: Env.hasOmdb ? Env.omdbApiKey : null,
    malClientId: Env.hasMal ? Env.malClientId : null,
  ),
);

final reviewScoresProvider = FutureProvider.family<ReviewScores, String>((
  ref,
  id,
) async {
  final title = await ref.watch(titleSummaryProvider(id).future);
  if (title == null) return const ReviewScores();
  return ref.watch(ratingsSourceProvider).scores(title);
});
