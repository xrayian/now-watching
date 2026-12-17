import '../../domain/media_title.dart';

abstract interface class CatalogSource {
  Future<MediaTitle?> summary(String id);
  Future<MediaTitle?> details(String id);
  Future<List<MediaTitle>> trending();
  Future<List<MediaTitle>> search(String query);
}
