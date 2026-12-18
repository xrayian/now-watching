import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/env.dart';
import '../data/sources/update_source.dart';
import '../domain/app_update.dart';
import 'core_providers.dart';

typedef UpdateCheck = ({bool ok, AppUpdate? update});

final updateSourceProvider = Provider<UpdateSource?>(
  (ref) => updateSourceFor(Env.updateChannel, repo: Env.updateRepo),
);

final updateProvider = AsyncNotifierProvider<UpdateNotifier, AppUpdate?>(
  UpdateNotifier.new,
);

class UpdateNotifier extends AsyncNotifier<AppUpdate?> {
  static const _lastCheckKey = 'update.lastCheck';
  static const _dismissedKey = 'update.dismissed';
  static const _interval = Duration(hours: 12);

  @override
  Future<AppUpdate?> build() async {
    final source = ref.watch(updateSourceProvider);
    final prefs = ref.watch(sharedPreferencesProvider);
    if (source == null || Env.appVersion.isEmpty) return null;
    final last = prefs.getInt(_lastCheckKey);
    if (last != null) {
      final age = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(last));
      if (!age.isNegative && age < _interval) return null;
    }
    final latest = await source.latest();
    if (latest == null) return null;
    await _markChecked(prefs);
    if (!isNewerVersion(latest.version, Env.appVersion)) return null;
    if (prefs.getString(_dismissedKey) == latest.version) return null;
    return latest;
  }

  Future<UpdateCheck> checkNow() async {
    final source = ref.read(updateSourceProvider);
    if (source == null) return (ok: false, update: null);
    final latest = await source.latest();
    if (latest == null) return (ok: false, update: null);
    await _markChecked(ref.read(sharedPreferencesProvider));
    final newer = Env.appVersion.isEmpty || isNewerVersion(latest.version, Env.appVersion);
    return (ok: true, update: newer ? latest : null);
  }

  Future<void> dismiss(AppUpdate update) async {
    state = const AsyncData(null);
    await ref.read(sharedPreferencesProvider).setString(_dismissedKey, update.version);
  }

  Future<void> _markChecked(SharedPreferences prefs) =>
      prefs.setInt(_lastCheckKey, DateTime.now().millisecondsSinceEpoch);
}
