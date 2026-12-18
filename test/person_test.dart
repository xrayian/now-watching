import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:my_watch_history/data/cache/disk_cache.dart';
import 'package:my_watch_history/data/sources/tmdb_catalog_source.dart';
import 'package:my_watch_history/domain/media_title.dart';
import 'package:my_watch_history/domain/person.dart';
import 'package:my_watch_history/domain/user_settings.dart';

class _NoCache extends DiskCache {
  _NoCache() : super('test');

  @override
  Future<CachedBytes?> read(String key) async => null;

  @override
  Future<void> write(String key, List<int> bytes) async {}
}

MediaTitle title(String id, {int votes = 0, MediaKind kind = MediaKind.movie}) => MediaTitle(
  id: id,
  kind: kind,
  name: id,
  year: '2010',
  overview: '',
  palette: MediaTitle.fallbackPalette,
  votes: votes,
);

PersonWork work(
  String id, {
  String department = 'Acting',
  String role = '',
  int votes = 100,
  List<int> genres = const [],
  int episodes = 0,
  MediaKind kind = MediaKind.movie,
}) => PersonWork(
  title: title(id, votes: votes, kind: kind),
  department: department,
  role: role,
  genreIds: genres,
  episodes: episodes,
);

Map<String, dynamic> credit(
  int id,
  String type, {
  String? character,
  String? job,
  String? department,
  int votes = 100,
  List<int> genres = const [],
}) => {
  'id': id,
  'media_type': type,
  if (type == 'movie') 'title': 'Title $id' else 'name': 'Title $id',
  'poster_path': '/p$id.jpg',
  'genre_ids': genres,
  'vote_count': votes,
  'popularity': 1.5,
  'character': ?character,
  'job': ?job,
  'department': ?department,
};

void main() {
  group('rankWorks', () {
    test('keeps the main department and sorts by popularity', () {
      final ranked = rankWorks([
        work('movie:1', department: 'Directing', role: 'Director', votes: 500),
        work('movie:2', department: 'Directing', role: 'Director', votes: 9000),
        work('movie:3', department: 'Directing', role: 'Director', votes: 2000),
        work('movie:4', role: 'Cameo', votes: 50000),
      ], department: 'Directing');
      expect([for (final w in ranked) w.title.id], ['movie:2', 'movie:3', 'movie:1']);
    });

    test('falls back to every department when the main one is thin', () {
      final ranked = rankWorks([
        work('movie:1', department: 'Directing', role: 'Director'),
        work('movie:2', role: 'Lead'),
      ], department: 'Directing');
      expect(ranked, hasLength(2));
    });

    test('drops talk shows and appearances as themselves', () {
      final ranked = rankWorks([
        work('tv:1', genres: [10767], votes: 90000, kind: MediaKind.series, episodes: 30),
        work('movie:2', role: 'Himself', votes: 90000),
        work('movie:3', role: 'Cobb'),
      ], department: 'Acting');
      expect([for (final w in ranked) w.title.id], ['movie:3']);
    });

    test('merges several jobs on one title', () {
      final ranked = rankWorks([
        work('movie:1', department: 'Writing', role: 'Screenplay'),
        work('movie:1', department: 'Writing', role: 'Story'),
        work('movie:2', department: 'Writing', role: 'Writer'),
        work('movie:3', department: 'Writing', role: 'Writer'),
      ], department: 'Writing');
      expect(ranked.first.role, 'Screenplay, Story');
      expect(ranked, hasLength(3));
    });

    test('ranks one-off guest spots below regular roles', () {
      final ranked = rankWorks([
        work('tv:1', votes: 5000, kind: MediaKind.series, episodes: 1),
        work('movie:2', votes: 1000),
        work('tv:3', votes: 900, kind: MediaKind.series, episodes: 40),
      ], department: 'Acting');
      expect([for (final w in ranked) w.title.id], ['movie:2', 'tv:3', 'tv:1']);
    });
  });

  test('fanPicks skips titles already in the library', () {
    final person = Person(
      id: 1,
      name: 'Christopher Nolan',
      department: 'Directing',
      biography: '',
      works: [
        work('movie:1', department: 'Directing', role: 'Director', votes: 3),
        work('movie:2', department: 'Directing', role: 'Director', votes: 2),
        work('movie:3', department: 'Directing', role: 'Director', votes: 1),
      ],
    );
    final picks = fanPicks(person, skip: {'movie:1'});
    expect([for (final t in picks) t.id], ['movie:2', 'movie:3']);
  });

  group('FollowedPerson', () {
    test('uses the surname in the fan row heading', () {
      const nolan = FollowedPerson(id: 525, name: 'Christopher Nolan', department: 'Directing');
      expect(nolan.fanReason, 'Because you’re a Nolan fan');
      const rdj = FollowedPerson(id: 3223, name: 'Robert Downey Jr.', department: 'Acting');
      expect(rdj.shortName, 'Downey');
      const zendaya = FollowedPerson(id: 505710, name: 'Zendaya', department: 'Acting');
      expect(zendaya.shortName, 'Zendaya');
    });

    test('round-trips through saved settings', () {
      const settings = UserSettings(
        fans: [FollowedPerson(id: 525, name: 'Christopher Nolan', department: 'Directing')],
      );
      final restored = UserSettings.fromJson(
        jsonDecode(jsonEncode(settings.toJson())) as Map<String, dynamic>,
      );
      expect(restored.isFanOf(525), isTrue);
      expect(restored.fans.single.name, 'Christopher Nolan');
      expect(UserSettings.fromJson(const {}).fans, isEmpty);
    });
  });

  test('formats birthdays for people', () {
    expect(formatDay('1970-07-30'), '30 July 1970');
    expect(formatDay('1970'), '1970');
  });

  group('TmdbCatalogSource', () {
    late List<Uri> calls;

    TmdbCatalogSource source(Map<String, Map<String, dynamic>> bodies) {
      calls = [];
      return TmdbCatalogSource(
        readToken: 'token',
        cache: _NoCache(),
        client: MockClient((request) async {
          calls.add(request.url);
          final body = bodies[request.url.path];
          if (body == null) return http.Response('{}', 404);
          return http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
        }),
      );
    }

    test('reads directors and cast with their ids', () async {
      final tmdb = source({
        '/3/movie/27205': {
          'id': 27205,
          'title': 'Inception',
          'release_date': '2010-07-15',
          'credits': {
            'cast': [
              {'id': 6193, 'name': 'Leonardo DiCaprio', 'character': 'Cobb', 'profile_path': '/leo.jpg'},
              {'id': 24045, 'name': 'Joseph Gordon-Levitt', 'character': 'Arthur'},
            ],
            'crew': [
              {'id': 525, 'name': 'Christopher Nolan', 'job': 'Director'},
              {'id': 525, 'name': 'Christopher Nolan', 'job': 'Writer'},
              {'id': 947, 'name': 'Hans Zimmer', 'job': 'Original Music Composer'},
            ],
          },
        },
      });
      final people = await tmdb.credits('movie:27205');
      expect([for (final p in people) p.name], [
        'Christopher Nolan',
        'Leonardo DiCaprio',
        'Joseph Gordon-Levitt',
      ]);
      expect(people.first.role, CreditRole.director);
      expect(people[1].part, 'Cobb');
      expect(people[1].photo, '${TmdbCatalogSource.imageBase}/w185/leo.jpg');
      await tmdb.summary('movie:27205');
      expect(calls, hasLength(1));
    });

    test('reads a person and their combined credits', () async {
      final tmdb = source({
        '/3/person/525': {
          'id': 525,
          'name': 'Christopher Nolan',
          'known_for_department': 'Directing',
          'biography': 'British and American filmmaker.',
          'birthday': '1970-07-30',
          'place_of_birth': 'London, England, UK',
          'combined_credits': {
            'cast': [
              credit(1, 'tv', character: 'Himself', genres: [10767], votes: 900000),
            ],
            'crew': [
              credit(27205, 'movie', job: 'Director', department: 'Directing', votes: 38000),
              credit(155, 'movie', job: 'Director', department: 'Directing', votes: 34000),
              credit(157336, 'movie', job: 'Director', department: 'Directing', votes: 36000),
              credit(157336, 'movie', job: 'Writer', department: 'Writing', votes: 36000),
            ],
          },
        },
      });
      final person = await tmdb.person(525);
      expect(person.knownFor, 'Director');
      expect(person.lifeLabel, 'Born 30 July 1970 · London, England, UK');
      final works = person.popularWorks();
      expect([for (final w in works) w.title.id], ['movie:27205', 'movie:157336', 'movie:155']);
      expect(works.first.title.name, 'Title 27205');
    });
  });
}
