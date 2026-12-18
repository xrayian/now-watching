import 'dart:convert';

import 'franchise.dart';

class FranchiseFeed {
  const FranchiseFeed({required this.franchises, this.updatedAt});

  factory FranchiseFeed.parse(String raw) {
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return FranchiseFeed(
      franchises: [
        for (final f in (json['franchises'] as List<dynamic>?) ?? [])
          Franchise.fromJson(f as Map<String, dynamic>),
      ],
      updatedAt: DateTime.tryParse((json['updatedAt'] as String?) ?? ''),
    );
  }

  final List<Franchise> franchises;
  final DateTime? updatedAt;
}
