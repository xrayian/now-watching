import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/media_title.dart';
import '../../domain/review_scores.dart';
import '../cache/disk_cache.dart';

class RatingsSource {
  RatingsSource({String? omdbKey, String? malClientId, http.Client? client, DiskCache? cache})
    : _omdbKey = omdbKey,
      _malClientId = malClientId,
      _client = client ?? http.Client(),
      _cache = cache ?? DiskCache('ratings', maxBytes: 4 * 1024 * 1024);

  static const _timeout = Duration(seconds: 15);
  static const _keepFound = Duration(days: 7);
  static const _keepMissing = Duration(days: 1);
  static const _jikanGap = Duration(milliseconds: 400);

  final String? _omdbKey;
  final String? _malClientId;
  final http.Client _client;
  final DiskCache _cache;
  Future<void> _jikanTurn = Future<void>.value();

  Future<ReviewScores> scores(MediaTitle title) async {
    final imdbId = title.imdbId;
    final omdbKey = imdbId == null ? null : _omdbKey;
    if (!title.anime && omdbKey == null) return ReviewScores(imdbId: imdbId);
    final key = DiskCache.keyFor('scores2|${title.id}|${imdbId ?? ''}|${omdbKey != null}');
    final cached = await _cache.read(key);
    final stale = cached == null ? null : _decode(cached.bytes);
    if (cached != null && stale != null && cached.age < (stale.isEmpty ? _keepMissing : _keepFound)) {
      return stale;
    }
    var complete = true;
    Future<ReviewScores?> attempt(Future<ReviewScores?> Function() load) async {
      try {
        return await load();
      } on Exception {
        complete = false;
        return null;
      }
    }

    final results = await Future.wait([
      if (title.anime) attempt(() => _mal(title)) else Future<ReviewScores?>.value(),
      if (title.anime) attempt(() => _aniList(title)) else Future<ReviewScores?>.value(),
      if (imdbId != null && omdbKey != null)
        attempt(() => _omdb(imdbId, omdbKey))
      else
        Future<ReviewScores?>.value(),
    ]);
    final mal = results[0];
    final aniList = results[1];
    final omdb = results[2];
    final fresh = ReviewScores(
      malScore: mal?.malScore,
      malUrl: mal?.malUrl,
      aniListScore: aniList?.aniListScore,
      aniListUrl: aniList?.aniListUrl,
      imdbId: imdbId,
      imdbRating: omdb?.imdbRating,
      imdbVotes: omdb?.imdbVotes,
      rottenTomatoes: omdb?.rottenTomatoes,
      metacritic: omdb?.metacritic,
    );
    if (!complete) return stale == null ? fresh : fresh.orElse(stale);
    unawaited(_cache.write(key, utf8.encode(jsonEncode(fresh.toJson()))));
    return fresh;
  }

  Future<ReviewScores?> _mal(MediaTitle title) async {
    final clientId = _malClientId;
    if (clientId != null) {
      try {
        final found = await _malApi(title, clientId);
        if (found != null) return found;
      } on Exception {
        return _jikanMal(title);
      }
    }
    return _jikanMal(title);
  }

  static String _query(String name) {
    final cleaned = name.replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ').trim();
    return cleaned.length > 60 ? cleaned.substring(0, 60).trim() : cleaned;
  }

  int? _yearOf(MediaTitle title) => int.tryParse(title.year.split(' ').first);

  ReviewScores? _malScores(Map<String, dynamic>? match) {
    if (match == null) return null;
    return ReviewScores(
      malScore: switch (match['score']) {
        final num n when n > 0 => n.toDouble(),
        _ => null,
      },
      malUrl: switch (match['url']) {
        final String url => url,
        _ => null,
      },
    );
  }

  Future<ReviewScores?> _malApi(MediaTitle title, String clientId) async {
    final query = _query(title.name);
    if (query.length < 3) return null;
    final res = await _client
        .get(
          Uri.https('api.myanimelist.net', '/v2/anime', {
            'q': query,
            'limit': '15',
            'fields': 'alternative_titles,start_date,media_type,mean,num_scoring_users',
          }),
          headers: {'X-MAL-CLIENT-ID': clientId, 'Accept': 'application/json'},
        )
        .timeout(_timeout);
    if (res.statusCode != 200) {
      throw http.ClientException('MyAnimeList answered ${res.statusCode}');
    }
    final body = jsonDecode(utf8.decode(res.bodyBytes));
    final data = body is Map<String, dynamic> ? body['data'] : null;
    if (data is! List<dynamic>) return null;
    return _malScores(
      pickMalMatch(
        [
          for (final item in data)
            if (item case {'node': final Map<String, dynamic> node}) malApiEntry(node),
        ],
        name: title.name,
        year: _yearOf(title),
        movie: title.isMovie,
      ),
    );
  }

  Future<ReviewScores?> _aniList(MediaTitle title) async {
    final res = await _client
        .post(
          Uri.https('graphql.anilist.co', '/'),
          headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
          body: jsonEncode({
            'query':
                'query (\$q: String) { Page(perPage: 15) { media(search: \$q, type: ANIME) { id siteUrl format averageScore popularity synonyms startDate { year } title { romaji english native } } } }',
            'variables': {'q': _query(title.name)},
          }),
        )
        .timeout(_timeout);
    if (res.statusCode != 200) {
      throw http.ClientException('AniList answered ${res.statusCode}');
    }
    final body = jsonDecode(utf8.decode(res.bodyBytes));
    final media = switch (body) {
      {'data': {'Page': {'media': final List<dynamic> list}}} => list,
      _ => null,
    };
    if (media == null) return null;
    final match = pickMalMatch(
      [
        for (final m in media)
          if (m is Map<String, dynamic>) aniListEntry(m),
      ],
      name: title.name,
      year: _yearOf(title),
      movie: title.isMovie,
    );
    if (match == null) return null;
    return ReviewScores(
      aniListScore: switch (match['score']) {
        final num n when n > 0 => n.toInt(),
        _ => null,
      },
      aniListUrl: switch (match['url']) {
        final String url => url,
        _ => null,
      },
    );
  }

  Future<ReviewScores?> _jikanMal(MediaTitle title) async {
    final res = await _jikan(
      Uri.https('api.jikan.moe', '/v4/anime', {
        'q': _query(title.name),
        'limit': '15',
        'order_by': 'members',
        'sort': 'desc',
        if (title.isMovie) 'type': 'movie',
      }),
    );
    if (res.statusCode != 200) {
      throw http.ClientException('Jikan answered ${res.statusCode}');
    }
    final body = jsonDecode(utf8.decode(res.bodyBytes));
    final data = body is Map<String, dynamic> ? body['data'] : null;
    if (data is! List<dynamic>) return null;
    return _malScores(
      pickMalMatch(data, name: title.name, year: _yearOf(title), movie: title.isMovie),
    );
  }

  Future<http.Response> _jikan(Uri uri) async {
    final previous = _jikanTurn;
    final done = Completer<void>();
    _jikanTurn = done.future;
    await previous;
    try {
      return await _client.get(uri, headers: {'Accept': 'application/json'}).timeout(_timeout);
    } finally {
      Timer(_jikanGap, done.complete);
    }
  }

  Future<ReviewScores?> _omdb(String imdbId, String apiKey) async {
    final res = await _client
        .get(
          Uri.https('www.omdbapi.com', '/', {'i': imdbId, 'apikey': apiKey}),
          headers: {'Accept': 'application/json'},
        )
        .timeout(_timeout);
    if (res.statusCode != 200) {
      throw http.ClientException('OMDb answered ${res.statusCode}');
    }
    final body = jsonDecode(utf8.decode(res.bodyBytes));
    if (body is! Map<String, dynamic> || body['Response'] != 'True') return null;
    int? tomatoes;
    int? metacritic;
    if (body['Ratings'] case final List<dynamic> ratings) {
      for (final r in ratings) {
        if (r case {'Source': 'Rotten Tomatoes', 'Value': final String value}) {
          tomatoes = int.tryParse(value.replaceAll('%', '').trim());
        }
        if (r case {'Source': 'Metacritic', 'Value': final String value}) {
          metacritic = int.tryParse(value.split('/').first.trim());
        }
      }
    }
    if (body['Metascore'] case final String m when metacritic == null) {
      metacritic = int.tryParse(m);
    }
    return ReviewScores(
      imdbId: imdbId,
      imdbRating: switch (body['imdbRating']) {
        final String s => double.tryParse(s),
        _ => null,
      },
      imdbVotes: switch (body['imdbVotes']) {
        final String s => int.tryParse(s.replaceAll(',', '')),
        _ => null,
      },
      rottenTomatoes: tomatoes,
      metacritic: metacritic,
    );
  }

  static ReviewScores? _decode(List<int> bytes) {
    try {
      final json = jsonDecode(utf8.decode(bytes));
      return json is Map<String, dynamic> ? ReviewScores.fromJson(json) : null;
    } on FormatException {
      return null;
    }
  }
}
