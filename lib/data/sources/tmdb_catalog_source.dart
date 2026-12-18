import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/media_title.dart';
import '../../domain/person.dart';
import '../../domain/search_rank.dart';
import '../../domain/shelf.dart';
import '../cache/disk_cache.dart';
import 'catalog_source.dart';

class TmdbException implements Exception {
  const TmdbException(this.statusCode);

  final int statusCode;

  @override
  String toString() => 'TMDB request failed with $statusCode';
}

class TmdbCatalogSource implements CatalogSource {
  TmdbCatalogSource({
    required String readToken,
    http.Client? client,
    DiskCache? cache,
  }) : _token = readToken,
       _client = client ?? http.Client(),
       _cache = cache ?? DiskCache('tmdb', maxBytes: 40 * 1024 * 1024);

  static const _host = 'api.themoviedb.org';
  static const imageBase = 'https://image.tmdb.org/t/p';

  final String _token;
  final http.Client _client;
  final DiskCache _cache;
  final _summaries = <String, MediaTitle>{};
  final _details = <String, MediaTitle>{};
  final _credits = <String, List<CreditPerson>>{};
  final _people = <int, Person>{};
  DateTime? _listsRefreshedAt;

  void refreshLists() => _listsRefreshedAt = DateTime.now();

  static bool _isList(String path) =>
      path.startsWith('/trending') ||
      path.startsWith('/discover') ||
      path.startsWith('/movie/now_playing') ||
      path.startsWith('/movie/top_rated');

  bool _fresh(String path, Duration age) {
    if (age >= _freshFor(path)) return false;
    final refreshed = _listsRefreshedAt;
    if (refreshed == null || !_isList(path)) return true;
    return DateTime.now().subtract(age).isAfter(refreshed);
  }

  static Duration _freshFor(String path) {
    if (path.startsWith('/trending')) return const Duration(hours: 6);
    if (path.startsWith('/search') ||
        path.startsWith('/discover') ||
        path.startsWith('/movie/now_playing')) {
      return const Duration(hours: 12);
    }
    return const Duration(days: 3);
  }

  Future<Map<String, dynamic>> _get(
    String path, [
    Map<String, String> query = const {},
  ]) async {
    final uri = Uri.https(_host, '/3$path', {'language': 'en-US', ...query});
    final key = DiskCache.keyFor(uri.toString());
    final cached = await _cache.read(key);
    if (cached != null && _fresh(path, cached.age)) {
      final hit = _decode(cached.bytes);
      if (hit != null) return hit;
    }
    try {
      final res = await _client
          .get(
            uri,
            headers: {
              'Authorization': 'Bearer $_token',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) throw TmdbException(res.statusCode);
      final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      unawaited(_cache.write(key, res.bodyBytes));
      return json;
    } on Exception {
      final stale = cached == null ? null : _decode(cached.bytes);
      if (stale != null) return stale;
      rethrow;
    }
  }

  static Map<String, dynamic>? _decode(List<int> bytes) {
    try {
      return jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    } on FormatException {
      return null;
    }
  }

  static (String, int)? parseId(String id) {
    final parts = id.split(':');
    if (parts.length != 2) return null;
    final number = int.tryParse(parts[1]);
    if (number == null || (parts[0] != 'tv' && parts[0] != 'movie')) {
      return null;
    }
    return (parts[0], number);
  }

  @override
  Future<MediaTitle?> summary(String id) async {
    final cached = _summaries[id] ?? _details[id];
    if (cached != null) return cached;
    final parsed = parseId(id);
    if (parsed == null) return null;
    final (kind, number) = parsed;
    final json = await _titleJson(kind, number);
    final title = kind == 'tv' ? _series(id, json) : _movie(id, json);
    _credits[id] = _creditsOf(json);
    _summaries[id] = title;
    return title;
  }

  Future<List<CreditPerson>> credits(String id) async {
    final cached = _credits[id];
    if (cached != null) return cached;
    final parsed = parseId(id);
    if (parsed == null) return const [];
    final (kind, number) = parsed;
    final json = await _titleJson(kind, number);
    _summaries[id] ??= kind == 'tv' ? _series(id, json) : _movie(id, json);
    return _credits[id] = _creditsOf(json);
  }

  Future<Map<String, dynamic>> _titleJson(String kind, int number) {
    final extras = kind == 'tv'
        ? 'credits,recommendations,content_ratings,external_ids'
        : 'credits,recommendations,release_dates';
    return _get('/$kind/$number', {'append_to_response': extras});
  }

  Future<Person> person(int id) async {
    final cached = _people[id];
    if (cached != null) return cached;
    final json = await _get('/person/$id', {'append_to_response': 'combined_credits'});
    final person = _person(id, json);
    _people[id] = person;
    return person;
  }

  static List<CreditPerson> _creditsOf(Map<String, dynamic> m) {
    final credits = (m['credits'] as Map<String, dynamic>?) ?? const {};
    final out = <CreditPerson>[];
    final seen = <int>{};
    void add(Object? raw, CreditRole role, String part) {
      if (raw is! Map<String, dynamic>) return;
      final id = (raw['id'] as num?)?.toInt();
      final name = (raw['name'] as String?)?.trim() ?? '';
      if (id == null || name.isEmpty || !seen.add(id)) return;
      out.add(
        CreditPerson(
          id: id,
          name: name,
          role: role,
          part: part,
          photo: _image(raw['profile_path'], 'w185'),
        ),
      );
    }

    for (final c in (m['created_by'] as List<dynamic>?) ?? const []) {
      add(c, CreditRole.creator, 'Creator');
    }
    for (final c in (credits['crew'] as List<dynamic>?) ?? const []) {
      if (c is Map<String, dynamic> && c['job'] == 'Director') {
        add(c, CreditRole.director, 'Director');
      }
    }
    for (final c in ((credits['cast'] as List<dynamic>?) ?? const []).take(20)) {
      final character = c is Map<String, dynamic> ? (c['character'] as String?)?.trim() : null;
      add(c, CreditRole.cast, character ?? '');
    }
    return out;
  }

  Person _person(int id, Map<String, dynamic> m) {
    final credits = (m['combined_credits'] as Map<String, dynamic>?) ?? const {};
    final works = <PersonWork>[];
    void add(Object? raw, String department, String role) {
      if (raw is! Map<String, dynamic>) return;
      final type = raw['media_type'] as String?;
      if (type != 'tv' && type != 'movie') return;
      if (raw['poster_path'] == null && raw['backdrop_path'] == null) return;
      final titleId = '$type:${raw['id']}';
      works.add(
        PersonWork(
          title: _summaries[titleId] ?? _lite(titleId, type!, raw),
          department: department,
          role: role.trim(),
          genreIds: [
            for (final g in (raw['genre_ids'] as List<dynamic>?) ?? const [])
              if (g is num) g.toInt(),
          ],
          episodes: (raw['episode_count'] as num?)?.toInt() ?? 0,
          popularity: (raw['popularity'] as num?)?.toDouble() ?? 0,
        ),
      );
    }

    for (final c in (credits['cast'] as List<dynamic>?) ?? const []) {
      add(c, 'Acting', c is Map<String, dynamic> ? (c['character'] as String?) ?? '' : '');
    }
    for (final c in (credits['crew'] as List<dynamic>?) ?? const []) {
      if (c is! Map<String, dynamic>) continue;
      add(c, (c['department'] as String?) ?? '', (c['job'] as String?) ?? '');
    }
    String? text(Object? value) => value is String && value.trim().isNotEmpty ? value.trim() : null;
    return Person(
      id: id,
      name: text(m['name']) ?? 'Unknown',
      department: text(m['known_for_department']) ?? '',
      biography: text(m['biography']) ?? '',
      photo: _image(m['profile_path'], 'h632'),
      born: text(m['birthday']),
      died: text(m['deathday']),
      birthplace: text(m['place_of_birth']),
      works: works,
    );
  }

  @override
  Future<MediaTitle?> details(String id) async {
    final cached = _details[id];
    if (cached != null) return cached;
    final base = await summary(id);
    if (base == null || base.isMovie) return base;
    final number = parseId(id)!.$2;
    final seasons = await Future.wait([
      for (final s in base.seasons) _season(number, s),
    ]);
    final full = MediaTitle(
      id: base.id,
      kind: base.kind,
      anime: base.anime,
      name: base.name,
      year: base.year,
      rating: base.rating,
      genres: base.genres,
      network: base.network,
      creditLabel: base.creditLabel,
      credit: base.credit,
      cast: base.cast,
      overview: base.overview,
      palette: base.palette,
      similar: base.similar,
      seasons: seasons,
      posterPath: base.posterPath,
      backdropPath: base.backdropPath,
      score: base.score,
      votes: base.votes,
      imdbId: base.imdbId,
    );
    _details[id] = full;
    return full;
  }

  Future<Season> _season(int tvId, Season placeholder) async {
    try {
      final json = await _get('/tv/$tvId/season/${placeholder.number}');
      final episodes = [
        for (final e in (json['episodes'] as List<dynamic>?) ?? [])
          Episode(
            number: (e as Map<String, dynamic>)['episode_number'] as int,
            title: (e['name'] as String?) ?? 'Episode ${e['episode_number']}',
            runtime: (e['runtime'] as int?) ?? placeholder.episodes.firstOrNull?.runtime ?? 0,
            overview: (e['overview'] as String?) ?? '',
            still: _image(e['still_path'], 'w300'),
            airDate: parseAirDate(e['air_date']),
          ),
      ];
      return Season(
        number: placeholder.number,
        name: (json['name'] as String?) ?? placeholder.name,
        airDate: parseAirDate(json['air_date']) ?? placeholder.airDate,
        plannedEpisodes: placeholder.plannedEpisodes,
        episodes: episodes.isEmpty ? placeholder.episodes : episodes,
      );
    } on Exception {
      return placeholder;
    }
  }

  Future<List<MediaTitle>> recommendations(String id) async {
    final parsed = parseId(id);
    if (parsed == null) return const [];
    final (kind, number) = parsed;
    final pages = await Future.wait([
      for (final page in ['1', '2']) _get('/$kind/$number/recommendations', {'page': page}),
    ]);
    return [for (final json in pages) ..._list(json, kind: kind)];
  }

  Future<List<MediaTitle>> byGenre(String genre, {required bool series}) async {
    final ids = series ? _tvGenreIds : _movieGenreIds;
    final genreId = ids[genre];
    if (genreId == null) return const [];
    final type = series ? 'tv' : 'movie';
    final json = await _get('/discover/$type', {
      'include_adult': 'false',
      'sort_by': 'popularity.desc',
      'with_genres': '$genreId',
      'vote_average.gte': '7',
      'vote_count.gte': series ? '300' : '800',
      if (series) 'without_genres': _noFiller,
    });
    return _list(json, kind: type);
  }

  static const _movieGenreIds = {
    'Action': 28,
    'Adventure': 12,
    'Animation': 16,
    'Comedy': 35,
    'Crime': 80,
    'Documentary': 99,
    'Drama': 18,
    'Family': 10751,
    'Fantasy': 14,
    'History': 36,
    'Horror': 27,
    'Music': 10402,
    'Mystery': 9648,
    'Romance': 10749,
    'Science Fiction': 878,
    'Thriller': 53,
    'War': 10752,
    'Western': 37,
  };

  static const _tvGenreIds = {
    'Action': 10759,
    'Adventure': 10759,
    'Animation': 16,
    'Comedy': 35,
    'Crime': 80,
    'Documentary': 99,
    'Drama': 18,
    'Family': 10751,
    'Fantasy': 10765,
    'Mystery': 9648,
    'Science Fiction': 10765,
    'War': 10768,
    'Western': 37,
  };

  static const _genreNamesById = {
    28: 'Action',
    12: 'Adventure',
    16: 'Animation',
    35: 'Comedy',
    80: 'Crime',
    99: 'Documentary',
    18: 'Drama',
    10751: 'Family',
    14: 'Fantasy',
    36: 'History',
    27: 'Horror',
    10402: 'Music',
    9648: 'Mystery',
    10749: 'Romance',
    878: 'Science Fiction',
    10770: 'TV Movie',
    53: 'Thriller',
    10752: 'War',
    37: 'Western',
    10759: 'Action & Adventure',
    10762: 'Kids',
    10763: 'News',
    10764: 'Reality',
    10765: 'Sci-Fi & Fantasy',
    10766: 'Soap',
    10767: 'Talk',
    10768: 'War & Politics',
  };

  static List<String> _genreNames(Map<String, dynamic> m) => [
    for (final g in (m['genre_ids'] as List<dynamic>?) ?? [])
      if (_genreNamesById[g] case final name?) name,
  ];

  @override
  Future<List<MediaTitle>> trending() async {
    final json = await _get('/trending/all/week');
    return _list(json);
  }

  static const _noFiller = '10763,10764,10766,10767';

  static String _day(int offset) =>
      DateTime.now().add(Duration(days: offset)).toIso8601String().substring(0, 10);

  @override
  Future<List<MediaTitle>> shelf(Shelf shelf) async {
    final (path, type, query) = switch (shelf) {
      Shelf.trendingSeries => ('/trending/tv/week', 'tv', <String, String>{}),
      Shelf.airingSeries => ('/discover/tv', 'tv', {
        'sort_by': 'popularity.desc',
        'air_date.gte': _day(-7),
        'air_date.lte': _day(0),
        'vote_count.gte': '50',
        'without_genres': _noFiller,
      }),
      Shelf.popularSeries => ('/discover/tv', 'tv', {
        'sort_by': 'popularity.desc',
        'vote_count.gte': '300',
        'without_genres': _noFiller,
      }),
      Shelf.topSeries => ('/discover/tv', 'tv', {
        'sort_by': 'vote_average.desc',
        'vote_count.gte': '2000',
        'without_genres': _noFiller,
      }),
      Shelf.trendingMovies => ('/trending/movie/week', 'movie', <String, String>{}),
      Shelf.nowPlaying => ('/movie/now_playing', 'movie', <String, String>{}),
      Shelf.popularMovies => ('/discover/movie', 'movie', {
        'sort_by': 'popularity.desc',
        'vote_count.gte': '300',
      }),
      Shelf.topMovies => ('/movie/top_rated', 'movie', <String, String>{}),
      Shelf.popularAnime => ('/discover/tv', 'tv', {
        'sort_by': 'popularity.desc',
        'with_genres': '16',
        'with_original_language': 'ja',
        'vote_count.gte': '50',
      }),
      Shelf.airingAnime => ('/discover/tv', 'tv', {
        'sort_by': 'popularity.desc',
        'with_genres': '16',
        'with_original_language': 'ja',
        'air_date.gte': _day(-14),
        'air_date.lte': _day(0),
      }),
      Shelf.topAnime => ('/discover/tv', 'tv', {
        'sort_by': 'vote_average.desc',
        'with_genres': '16',
        'with_original_language': 'ja',
        'vote_count.gte': '500',
      }),
      Shelf.animeMovies => ('/discover/movie', 'movie', {
        'sort_by': 'popularity.desc',
        'with_genres': '16',
        'with_original_language': 'ja',
        'vote_count.gte': '200',
      }),
    };
    final json = await _get(path, {'include_adult': 'false', ...query});
    return _list(json, kind: type).where(shelf.scope.matches).toList();
  }

  @override
  Future<List<MediaTitle>> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final params = {'query': q, 'include_adult': 'false'};
    final pages = await Future.wait([
      _get('/search/multi', params),
      _get('/search/multi', {...params, 'page': '2'})
          .catchError((Object _) => const <String, dynamic>{}),
    ]);
    final popularity = <String, double>{};
    for (final json in pages) {
      for (final r in (json['results'] as List<dynamic>?) ?? []) {
        final m = r as Map<String, dynamic>;
        popularity['${m['media_type']}:${m['id']}'] =
            (m['popularity'] as num?)?.toDouble() ?? 0;
      }
    }
    final seen = <String>{};
    final titles = [
      for (final json in pages) ..._list(json),
    ].where((t) => seen.add(t.id));
    return rankSearchResults(
      titles,
      q,
      title: (t) => t.name,
      votes: (t) => t.votes,
      popularity: (t) => popularity[t.id] ?? 0,
    );
  }

  Future<MediaTitle?> findByImdb(String imdbId) async {
    final json = await _get('/find/$imdbId', {'external_source': 'imdb_id'});
    for (final (key, type) in const [('movie_results', 'movie'), ('tv_results', 'tv')]) {
      for (final r in (json[key] as List<dynamic>?) ?? []) {
        final m = r as Map<String, dynamic>;
        final id = '$type:${m['id']}';
        return _summaries[id] ?? _lite(id, type, m);
      }
    }
    return null;
  }

  Future<List<MediaTitle>> searchTyped(
    String query, {
    required bool series,
    String? year,
  }) async {
    if (query.trim().isEmpty) return const [];
    final type = series ? 'tv' : 'movie';
    final json = await _get('/search/$type', {
      'query': query.trim(),
      'include_adult': 'false',
      if (year != null && year.isNotEmpty) (series ? 'first_air_date_year' : 'year'): year,
    });
    return _list(json, kind: type);
  }

  List<MediaTitle> _list(Map<String, dynamic> json, {String? kind}) {
    final out = <MediaTitle>[];
    for (final r in (json['results'] as List<dynamic>?) ?? []) {
      final m = r as Map<String, dynamic>;
      final type = (m['media_type'] as String?) ?? kind;
      if (type != 'tv' && type != 'movie') continue;
      if (m['poster_path'] == null && m['backdrop_path'] == null) continue;
      final id = '$type:${m['id']}';
      out.add(_summaries[id] ?? _lite(id, type!, m));
    }
    return out;
  }

  MediaTitle _lite(String id, String type, Map<String, dynamic> m) {
    final date = (m['release_date'] ?? m['first_air_date']) as String?;
    return MediaTitle(
      id: id,
      kind: type == 'tv' ? MediaKind.series : MediaKind.movie,
      anime: _isAnime(m),
      name: ((m['title'] ?? m['name']) as String?) ?? 'Untitled',
      year: _year(date),
      overview: (m['overview'] as String?) ?? '',
      palette: MediaTitle.paletteFor(id),
      genres: _genreNames(m),
      posterPath: _image(m['poster_path'], 'w342'),
      backdropPath: _image(m['backdrop_path'], 'w780'),
      score: (m['vote_average'] as num?)?.toDouble(),
      votes: (m['vote_count'] as num?)?.toInt() ?? 0,
    );
  }

  MediaTitle _series(String id, Map<String, dynamic> m) {
    final runtimes = (m['episode_run_time'] as List<dynamic>?) ?? [];
    final fallbackRuntime = runtimes.isEmpty ? 0 : runtimes.first as int;
    final seasons = <Season>[];
    final upcoming = m['next_episode_to_air'] as Map<String, dynamic>?;
    final ended = m['status'] == 'Ended' || m['status'] == 'Canceled';
    for (final s in (m['seasons'] as List<dynamic>?) ?? []) {
      final season = s as Map<String, dynamic>;
      final number = season['season_number'] as int;
      final count = (season['episode_count'] as int?) ?? 0;
      var airDate = parseAirDate(season['air_date']);
      if (upcoming != null && upcoming['season_number'] == number && upcoming['episode_number'] == 1) {
        airDate ??= parseAirDate(upcoming['air_date']);
      }
      if (number == 0 || (count == 0 && (ended || (airDate == null && upcoming?['season_number'] != number)))) {
        continue;
      }
      seasons.add(
        Season(
          number: number,
          name: (season['name'] as String?) ?? 'Season $number',
          airDate: airDate,
          plannedEpisodes: count,
          episodes: [
            for (var e = 1; e <= count; e++)
              Episode(
                number: e,
                title: 'Episode $e',
                runtime: fallbackRuntime,
                overview: '',
              ),
          ],
        ),
      );
    }
    final first = _year(m['first_air_date'] as String?);
    final last = _year(m['last_air_date'] as String?);
    final creators = [
      for (final c in (m['created_by'] as List<dynamic>?) ?? [])
        (c as Map<String, dynamic>)['name'] as String,
    ];
    final networks = (m['networks'] as List<dynamic>?) ?? [];
    return MediaTitle(
      id: id,
      kind: MediaKind.series,
      anime: _isAnime(m),
      name: (m['name'] as String?) ?? 'Untitled',
      year: ended && last != first && last.isNotEmpty ? '$first to $last' : first,
      rating: _tvRating(m),
      genres: _genres(m),
      network: networks.isEmpty
          ? null
          : (networks.first as Map<String, dynamic>)['name'] as String?,
      creditLabel: creators.isEmpty ? null : 'Created by',
      credit: creators.isEmpty ? null : creators.join(', '),
      cast: _cast(m),
      overview: (m['overview'] as String?) ?? '',
      palette: MediaTitle.paletteFor(id),
      similar: _recommendations(m),
      seasons: seasons,
      posterPath: _image(m['poster_path'], 'w342'),
      backdropPath: _image(m['backdrop_path'], 'w780'),
      score: (m['vote_average'] as num?)?.toDouble(),
      votes: (m['vote_count'] as num?)?.toInt() ?? 0,
      imdbId: _imdbId((m['external_ids'] as Map<String, dynamic>?)?['imdb_id']),
    );
  }

  MediaTitle _movie(String id, Map<String, dynamic> m) {
    final crew = ((m['credits'] as Map<String, dynamic>?)?['crew'] as List<dynamic>?) ?? [];
    final directors = [
      for (final c in crew)
        if ((c as Map<String, dynamic>)['job'] == 'Director') c['name'] as String,
    ];
    return MediaTitle(
      id: id,
      kind: MediaKind.movie,
      anime: _isAnime(m),
      name: (m['title'] as String?) ?? 'Untitled',
      year: _year(m['release_date'] as String?),
      rating: _movieRating(m),
      genres: _genres(m),
      creditLabel: directors.isEmpty ? null : 'Directed by',
      credit: directors.isEmpty ? null : directors.join(', '),
      cast: _cast(m),
      overview: (m['overview'] as String?) ?? '',
      palette: MediaTitle.paletteFor(id),
      similar: _recommendations(m),
      runtime: m['runtime'] as int?,
      posterPath: _image(m['poster_path'], 'w342'),
      backdropPath: _image(m['backdrop_path'], 'w780'),
      score: (m['vote_average'] as num?)?.toDouble(),
      votes: (m['vote_count'] as num?)?.toInt() ?? 0,
      imdbId: _imdbId(m['imdb_id']),
    );
  }

  static String _year(String? date) =>
      date == null || date.length < 4 ? '' : date.substring(0, 4);

  static String? _imdbId(Object? id) =>
      id is String && id.startsWith('tt') ? id : null;

  static String? _image(Object? path, String size) =>
      path is String && path.isNotEmpty ? '$imageBase/$size$path' : null;

  static bool _isAnime(Map<String, dynamic> m) {
    final genreIds = [
      ...((m['genre_ids'] as List<dynamic>?) ?? []),
      for (final g in (m['genres'] as List<dynamic>?) ?? [])
        (g as Map<String, dynamic>)['id'],
    ];
    final countries = [
      ...((m['origin_country'] as List<dynamic>?) ?? []),
    ];
    return genreIds.contains(16) &&
        (m['original_language'] == 'ja' || countries.contains('JP'));
  }

  static List<String> _genres(Map<String, dynamic> m) => [
    for (final g in (m['genres'] as List<dynamic>?) ?? [])
      (g as Map<String, dynamic>)['name'] as String,
  ];

  static List<String> _cast(Map<String, dynamic> m) => [
    for (final c in (((m['credits'] as Map<String, dynamic>?)?['cast']
                as List<dynamic>?) ??
            [])
        .take(6))
      (c as Map<String, dynamic>)['name'] as String,
  ];

  static List<String> _recommendations(Map<String, dynamic> m) {
    final results =
        ((m['recommendations'] as Map<String, dynamic>?)?['results']
            as List<dynamic>?) ??
        [];
    return [
      for (final r in results.take(12))
        if ((r as Map<String, dynamic>)['media_type'] == 'tv' ||
            r['media_type'] == 'movie')
          '${r['media_type']}:${r['id']}',
    ];
  }

  static String? _tvRating(Map<String, dynamic> m) {
    final results =
        ((m['content_ratings'] as Map<String, dynamic>?)?['results']
            as List<dynamic>?) ??
        [];
    for (final r in results) {
      final map = r as Map<String, dynamic>;
      if (map['iso_3166_1'] == 'US') return map['rating'] as String?;
    }
    return null;
  }

  static String? _movieRating(Map<String, dynamic> m) {
    final results =
        ((m['release_dates'] as Map<String, dynamic>?)?['results']
            as List<dynamic>?) ??
        [];
    for (final r in results) {
      final map = r as Map<String, dynamic>;
      if (map['iso_3166_1'] != 'US') continue;
      for (final d in (map['release_dates'] as List<dynamic>?) ?? []) {
        final cert = (d as Map<String, dynamic>)['certification'] as String?;
        if (cert != null && cert.isNotEmpty) return cert;
      }
    }
    return null;
  }
}
