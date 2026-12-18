import 'package:flutter_test/flutter_test.dart';
import 'package:my_watch_history/domain/search_rank.dart';

typedef Hit = ({String name, int votes, double popularity});

List<String> rank(List<Hit> hits, String query) => [
  for (final hit in rankSearchResults(
    hits,
    query,
    title: (h) => h.name,
    votes: (h) => h.votes,
    popularity: (h) => h.popularity,
  ))
    hit.name,
];

void main() {
  group('matchTitle', () {
    test('tells exact, prefix, word and partial matches apart', () {
      expect(matchTitle('Dune', 'dune'), TitleMatch.exact);
      expect(matchTitle('Dune: Part Two', 'dune part'), TitleMatch.prefix);
      expect(matchTitle('El Camino: A Breaking Bad Movie', 'breaking'), TitleMatch.word);
      expect(matchTitle('Unbreakable', 'break'), TitleMatch.partial);
    });

    test('ignores case and punctuation', () {
      expect(matchTitle('Spider-Man: No Way Home', 'spider man no way home'), TitleMatch.exact);
    });
  });

  group('rankSearchResults', () {
    test('puts well-known titles ahead of obscure text matches', () {
      final hits = <Hit>[
        (name: 'The Office Mix', votes: 3, popularity: 0.6),
        (name: 'The Office', votes: 3200, popularity: 180),
        (name: 'The Office', votes: 4100, popularity: 25),
        (name: 'Office Space', votes: 2900, popularity: 20),
      ];
      expect(rank(hits, 'office').first, 'The Office');
      expect(rank(hits, 'office').last, 'The Office Mix');
    });

    test('lets an exact match beat a slightly more popular partial match', () {
      final hits = <Hit>[
        (name: 'Dune: Part Two', votes: 7000, popularity: 90),
        (name: 'Dune', votes: 13000, popularity: 100),
        (name: 'Dune', votes: 4, popularity: 1),
      ];
      expect(rank(hits, 'dune'), ['Dune', 'Dune: Part Two', 'Dune']);
    });

    test('keeps a popular sequel ahead of an obscure exact match', () {
      final hits = <Hit>[
        (name: 'Frieren', votes: 2, popularity: 0.4),
        (name: 'Frieren: Beyond Journey’s End', votes: 520, popularity: 60),
      ];
      expect(rank(hits, 'frieren').first, 'Frieren: Beyond Journey’s End');
    });

    test('falls back to match quality and then source order without votes', () {
      final hits = <Hit>[
        (name: 'Better Call Saul', votes: 0, popularity: 0),
        (name: 'Saul', votes: 0, popularity: 0),
        (name: 'Saul and Sons', votes: 0, popularity: 0),
        (name: 'Son of Saul', votes: 0, popularity: 0),
      ];
      expect(rank(hits, 'saul'), ['Saul', 'Saul and Sons', 'Better Call Saul', 'Son of Saul']);
    });
  });
}
