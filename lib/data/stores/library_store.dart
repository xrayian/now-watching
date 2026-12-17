import '../../domain/title_progress.dart';
import '../../domain/user_settings.dart';

abstract interface class LibraryStore {
  Stream<Map<String, TitleProgress>> watchLibrary();
  Future<void> put(TitleProgress progress);
  Future<void> remove(String titleId);
  Stream<UserSettings> watchSettings();
  Future<void> putSettings(UserSettings settings);
}
