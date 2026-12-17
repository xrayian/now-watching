import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/title_progress.dart';
import '../../domain/user_settings.dart';
import 'library_store.dart';

class LocalLibraryStore implements LibraryStore {
  LocalLibraryStore(this._prefs) {
    _library = _readLibrary();
    _settings = UserSettings.fromJson(_readJson(_settingsKey));
  }

  static const _libraryKey = 'library.v1';
  static const _settingsKey = 'settings.v1';

  final SharedPreferences _prefs;
  final _libraryChanges = StreamController<Map<String, TitleProgress>>.broadcast();
  final _settingsChanges = StreamController<UserSettings>.broadcast();
  late Map<String, TitleProgress> _library;
  late UserSettings _settings;

  Map<String, dynamic>? _readJson(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  Map<String, TitleProgress> _readLibrary() {
    final json = _readJson(_libraryKey) ?? const {};
    return {
      for (final e in json.entries)
        e.key: TitleProgress.fromJson(e.key, e.value as Map<String, dynamic>),
    };
  }

  Future<void> _saveLibrary() async {
    await _prefs.setString(
      _libraryKey,
      jsonEncode({for (final e in _library.entries) e.key: e.value.toJson()}),
    );
    _libraryChanges.add(Map.unmodifiable(_library));
  }

  @override
  Stream<Map<String, TitleProgress>> watchLibrary() async* {
    yield Map.unmodifiable(_library);
    yield* _libraryChanges.stream;
  }

  @override
  Future<void> put(TitleProgress progress) {
    _library = {..._library, progress.titleId: progress};
    return _saveLibrary();
  }

  @override
  Future<void> remove(String titleId) {
    _library = {..._library}..remove(titleId);
    return _saveLibrary();
  }

  @override
  Stream<UserSettings> watchSettings() async* {
    yield _settings;
    yield* _settingsChanges.stream;
  }

  @override
  Future<void> putSettings(UserSettings settings) async {
    _settings = settings;
    await _prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
    _settingsChanges.add(settings);
  }
}
