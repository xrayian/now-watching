import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/franchise_feed.dart';

class FirestoreFranchiseSource {
  FirestoreFranchiseSource({FirebaseFirestore? firestore})
    : _doc = (firestore ?? FirebaseFirestore.instance).doc('catalog/franchises');

  final DocumentReference<Map<String, dynamic>> _doc;

  Future<FranchiseFeed?> fetch() async {
    try {
      return _parse(await _doc.get().timeout(const Duration(seconds: 8)));
    } on Exception {
      try {
        return _parse(await _doc.get(const GetOptions(source: Source.cache)));
      } on Exception {
        return null;
      }
    }
  }

  FranchiseFeed? _parse(DocumentSnapshot<Map<String, dynamic>> snap) {
    final raw = snap.data()?['data'];
    return raw is String ? FranchiseFeed.parse(raw) : null;
  }
}
