import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/franchise_feed.dart';

class FirestoreFranchiseSource {
  FirestoreFranchiseSource({FirebaseFirestore? firestore})
    : _doc = (firestore ?? FirebaseFirestore.instance).doc('catalog/franchises');

  final DocumentReference<Map<String, dynamic>> _doc;

  Future<FranchiseFeed?> fetch() async {
    try {
      final snap = await _doc.get().timeout(const Duration(seconds: 8));
      final raw = snap.data()?['data'];
      if (raw is! String) return null;
      return FranchiseFeed.parse(raw);
    } on Exception {
      return null;
    }
  }
}
