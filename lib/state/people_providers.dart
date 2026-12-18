import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/person.dart';
import 'core_providers.dart';

final titleCreditsProvider = FutureProvider.family<List<CreditPerson>, String>(
  (ref, id) => ref.watch(catalogRepositoryProvider).credits(id),
);

final personProvider = FutureProvider.family<Person?, int>(
  (ref, id) => ref.watch(catalogRepositoryProvider).person(id),
);
