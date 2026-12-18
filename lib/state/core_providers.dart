import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/env.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/catalog_repository.dart';
import '../data/repositories/firebase_auth_repository.dart';
import '../data/repositories/local_auth_repository.dart';
import '../data/sources/asset_catalog_source.dart';
import '../data/sources/firestore_franchise_source.dart';
import '../data/sources/tmdb_catalog_source.dart';
import '../data/stores/firestore_library_store.dart';
import '../data/stores/library_store.dart';
import '../data/stores/local_library_store.dart';
import '../domain/app_user.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Override sharedPreferencesProvider'),
);

final firebaseReadyProvider = Provider<bool>((ref) => false);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (ref.watch(firebaseReadyProvider)) return FirebaseAuthRepository();
  return LocalAuthRepository(ref.watch(sharedPreferencesProvider));
});

final authStateProvider = StreamProvider<AppUser?>(
  (ref) => ref.watch(authRepositoryProvider).changes(),
);

final libraryStoreProvider = Provider<LibraryStore?>((ref) {
  final user = ref.watch(authStateProvider.select((s) => s.value));
  if (user == null) return null;
  if (ref.watch(firebaseReadyProvider)) {
    return FirestoreLibraryStore(uid: user.uid);
  }
  return LocalLibraryStore(ref.watch(sharedPreferencesProvider));
});

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => CatalogRepository(
    assets: AssetCatalogSource(),
    tmdb: Env.hasTmdb ? TmdbCatalogSource(readToken: Env.tmdbReadToken) : null,
    remoteFranchises: ref.watch(firebaseReadyProvider) ? FirestoreFranchiseSource().fetch : null,
  ),
);
