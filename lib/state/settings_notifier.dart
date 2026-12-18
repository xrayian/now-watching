import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/stores/library_store.dart';
import '../domain/person.dart';
import '../domain/user_settings.dart';
import 'core_providers.dart';

final settingsProvider = NotifierProvider<SettingsNotifier, UserSettings>(
  SettingsNotifier.new,
);

class SettingsNotifier extends Notifier<UserSettings> {
  LibraryStore? _store;

  @override
  UserSettings build() {
    _store = ref.watch(libraryStoreProvider);
    final store = _store;
    if (store == null) return const UserSettings();
    final sub = store.watchSettings().listen((s) => state = s);
    ref.onDispose(sub.cancel);
    return const UserSettings();
  }

  void _save(UserSettings next) {
    state = next;
    final store = _store;
    if (store != null) unawaited(store.putSettings(next));
  }

  void setHideSpoilers(bool value) => _save(state.copyWith(hideSpoilers: value));

  void setAlerts(bool value) => _save(state.copyWith(newEpisodeAlerts: value));

  void completeTaste() => _save(state.copyWith(tasteDone: true));

  void dismiss(String id) => _save(state.copyWith(dismissed: {...state.dismissed, id}));

  void undismiss(String id) =>
      _save(state.copyWith(dismissed: {...state.dismissed}..remove(id)));

  void clearDismissed() => _save(state.copyWith(dismissed: const {}));

  void setAccent(String accent) => _save(state.copyWith(accent: accent));

  void setAvatar(String avatar) => _save(state.copyWith(avatar: avatar));

  void setSyncRule(SyncRule rule) => _save(state.copyWith(syncRule: rule));

  void becomeFan(FollowedPerson person) => _save(
    state.copyWith(fans: [person, ...state.fans.where((f) => f.id != person.id)]),
  );

  void stopBeingFan(int personId) => _save(
    state.copyWith(fans: state.fans.where((f) => f.id != personId).toList()),
  );

  void addRecentSearch(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return;
    final next = [q, ...state.recentSearches.where((r) => r != q)].take(8).toList();
    _save(state.copyWith(recentSearches: next));
  }

  void removeRecentSearch(String query) => _save(
    state.copyWith(
      recentSearches: state.recentSearches.where((r) => r != query).toList(),
    ),
  );
}
