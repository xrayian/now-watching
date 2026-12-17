import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/title_progress.dart';
import '../../domain/user_settings.dart';
import 'library_store.dart';

class FirestoreLibraryStore implements LibraryStore {
  FirestoreLibraryStore({required String uid, FirebaseFirestore? firestore})
    : _user = (firestore ?? FirebaseFirestore.instance).collection('users').doc(uid);

  final DocumentReference<Map<String, dynamic>> _user;

  CollectionReference<Map<String, dynamic>> get _library =>
      _user.collection('library');

  static String _docId(String titleId) => titleId.replaceAll(':', '_');

  @override
  Stream<Map<String, TitleProgress>> watchLibrary() =>
      _library.snapshots().map(
        (snap) => {
          for (final doc in snap.docs)
            if (doc.data()['titleId'] is String)
              doc.data()['titleId'] as String: TitleProgress.fromJson(
                doc.data()['titleId'] as String,
                doc.data(),
              ),
        },
      );

  @override
  Future<void> put(TitleProgress progress) => _library
      .doc(_docId(progress.titleId))
      .set({'titleId': progress.titleId, ...progress.toJson()});

  @override
  Future<void> remove(String titleId) => _library.doc(_docId(titleId)).delete();

  @override
  Stream<UserSettings> watchSettings() => _user.snapshots().map(
    (doc) => UserSettings.fromJson(doc.data()?['settings'] as Map<String, dynamic>?),
  );

  @override
  Future<void> putSettings(UserSettings settings) =>
      _user.set({'settings': settings.toJson()}, SetOptions(merge: true));
}
