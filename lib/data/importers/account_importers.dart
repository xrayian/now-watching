import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/import_entry.dart';
import '../../domain/title_progress.dart';
import 'file_importers.dart';

class AccountImporters {
  AccountImporters({
    required this.malClientId,
    required this.traktClientId,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String malClientId;
  final String traktClientId;
  final http.Client _client;

  static const _timeout = Duration(seconds: 20);

  Future<dynamic> _json(http.BaseRequest request, String who) async {
    final http.Response res;
    try {
      res = await http.Response.fromStream(await _client.send(request).timeout(_timeout));
    } on Exception {
      throw ImportException('Couldn’t reach $who. Check your connection and try again.');
    }
    if (res.statusCode == 404) {
      throw ImportException('$who couldn’t find that username.');
    }
    if (res.statusCode == 401 || res.statusCode == 403) {
      throw ImportException('That $who list is private. Make it public, then try again.');
    }
    if (res.statusCode == 429) {
      throw ImportException('$who is busy right now. Try again in a minute.');
    }
    if (res.statusCode != 200) {
      throw ImportException('$who didn’t answer (${res.statusCode}). Try again later.');
    }
    try {
      return jsonDecode(utf8.decode(res.bodyBytes));
    } on FormatException {
      throw ImportException('$who sent something unexpected. Try again later.');
    }
  }

  Future<List<ImportEntry>> aniList(String username) async {
    const query = r'''
query ($name: String) {
  MediaListCollection(userName: $name, type: ANIME) {
    lists {
      entries {
        status
        progress
        score(format: POINT_10_DECIMAL)
        media {
          format
          episodes
          synonyms
          seasonYear
          startDate { year }
          title { romaji english }
        }
      }
    }
  }
}''';
    final request = http.Request('POST', Uri.https('graphql.anilist.co', '/'))
      ..headers.addAll({'Content-Type': 'application/json', 'Accept': 'application/json'})
      ..body = jsonEncode({
        'query': query,
        'variables': {'name': username.trim()},
      });
    final http.Response res;
    try {
      res = await http.Response.fromStream(await _client.send(request).timeout(_timeout));
    } on Exception {
      throw const ImportException('Couldn’t reach AniList. Check your connection and try again.');
    }
    final Map<String, dynamic> json;
    try {
      json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } on FormatException {
      throw const ImportException('AniList sent something unexpected. Try again later.');
    }
    final errors = json['errors'] as List<dynamic>?;
    if (errors != null && errors.isNotEmpty) {
      final message = '${(errors.first as Map<String, dynamic>)['message']}'.toLowerCase();
      if (message.contains('private')) {
        throw const ImportException('That AniList list is private. Make it public, then try again.');
      }
      if (res.statusCode == 404 || message.contains('not found')) {
        throw const ImportException('AniList couldn’t find that username.');
      }
      throw const ImportException('AniList didn’t answer. Try again later.');
    }
    final lists = (((json['data'] as Map<String, dynamic>?)?['MediaListCollection']
                as Map<String, dynamic>?)?['lists']
            as List<dynamic>?) ??
        const [];
    final out = <ImportEntry>[];
    for (final list in lists) {
      for (final e in ((list as Map<String, dynamic>)['entries'] as List<dynamic>?) ?? const []) {
        final entry = e as Map<String, dynamic>;
        final media = entry['media'] as Map<String, dynamic>;
        final title = media['title'] as Map<String, dynamic>;
        final english = title['english'] as String?;
        final romaji = title['romaji'] as String?;
        final name = english ?? romaji;
        if (name == null) continue;
        final year = media['seasonYear'] ?? (media['startDate'] as Map<String, dynamic>?)?['year'];
        out.add(
          ImportEntry(
            name: name,
            altNames: [
              if (romaji != null && romaji != name) romaji,
              for (final s in (media['synonyms'] as List<dynamic>?) ?? const []) '$s',
            ],
            year: year == null ? '' : '$year',
            series: media['format'] != 'MOVIE',
            anime: true,
            status: switch (entry['status']) {
              'COMPLETED' || 'REPEATING' => ImportStatus.watched,
              'CURRENT' => ImportStatus.watching,
              'PAUSED' => ImportStatus.paused,
              'DROPPED' => ImportStatus.dropped,
              _ => ImportStatus.planned,
            },
            progress: (entry['progress'] as num?)?.toInt() ?? 0,
            score: (entry['score'] as num?)?.toDouble() ?? 0,
          ),
        );
      }
    }
    return out;
  }

  Future<List<ImportEntry>> myAnimeList(String username) async {
    final out = <ImportEntry>[];
    Uri? next = Uri.https('api.myanimelist.net', '/v2/users/${Uri.encodeComponent(username.trim())}/animelist', {
      'fields': 'list_status,alternative_titles,start_date,media_type',
      'limit': '1000',
      'nsfw': 'true',
    });
    while (next != null) {
      final request = http.Request('GET', next)..headers['X-MAL-CLIENT-ID'] = malClientId;
      final json = await _json(request, 'MyAnimeList') as Map<String, dynamic>;
      for (final d in (json['data'] as List<dynamic>?) ?? const []) {
        final node = (d as Map<String, dynamic>)['node'] as Map<String, dynamic>;
        final status = d['list_status'] as Map<String, dynamic>?;
        final alt = node['alternative_titles'] as Map<String, dynamic>?;
        final english = alt?['en'] as String?;
        final romaji = node['title'] as String;
        final hasEnglish = english != null && english.isNotEmpty;
        final start = node['start_date'] as String?;
        out.add(
          ImportEntry(
            name: hasEnglish ? english : romaji,
            altNames: [
              if (hasEnglish) romaji,
              for (final s in (alt?['synonyms'] as List<dynamic>?) ?? const []) '$s',
            ],
            year: start != null && start.length >= 4 ? start.substring(0, 4) : '',
            series: node['media_type'] != 'movie',
            anime: true,
            status: malStatus('${status?['status'] ?? ''}'),
            progress: (status?['num_episodes_watched'] as num?)?.toInt() ?? 0,
            score: (status?['score'] as num?)?.toDouble() ?? 0,
          ),
        );
      }
      final link = (json['paging'] as Map<String, dynamic>?)?['next'] as String?;
      next = link == null ? null : Uri.tryParse(link);
    }
    return out;
  }

  Future<List<ImportEntry>> trakt(String username) async {
    final user = Uri.encodeComponent(username.trim());
    Future<List<dynamic>> get(String path) async {
      final request = http.Request('GET', Uri.https('api.trakt.tv', '/users/$user/$path'))
        ..headers.addAll({
          'Content-Type': 'application/json',
          'trakt-api-version': '2',
          'trakt-api-key': traktClientId,
        });
      return (await _json(request, 'Trakt') as List<dynamic>?) ?? const [];
    }

    final results = await Future.wait([
      get('watched/movies'),
      get('watched/shows'),
      get('watchlist/movies'),
      get('watchlist/shows'),
    ]);
    ImportEntry entry(Map<String, dynamic> item, {required bool series, required ImportStatus status, Set<String> episodes = const {}}) {
      final ids = (item['ids'] as Map<String, dynamic>?) ?? const {};
      final tmdb = ids['tmdb'];
      return ImportEntry(
        name: (item['title'] as String?) ?? '',
        year: item['year'] == null ? '' : '${item['year']}',
        series: series,
        tmdbId: tmdb == null ? null : '${series ? 'tv' : 'movie'}:$tmdb',
        imdbId: ids['imdb'] as String?,
        status: status,
        episodes: episodes,
      );
    }

    return [
      for (final w in results[0])
        entry((w as Map<String, dynamic>)['movie'] as Map<String, dynamic>, series: false, status: ImportStatus.watched),
      for (final w in results[1])
        entry(
          (w as Map<String, dynamic>)['show'] as Map<String, dynamic>,
          series: true,
          status: ImportStatus.watching,
          episodes: {
            for (final s in (w['seasons'] as List<dynamic>?) ?? const [])
              if (((s as Map<String, dynamic>)['number'] as int?) != 0)
                for (final e in (s['episodes'] as List<dynamic>?) ?? const [])
                  TitleProgress.key(s['number'] as int, (e as Map<String, dynamic>)['number'] as int),
          },
        ),
      for (final w in results[2])
        entry((w as Map<String, dynamic>)['movie'] as Map<String, dynamic>, series: false, status: ImportStatus.planned),
      for (final w in results[3])
        entry((w as Map<String, dynamic>)['show'] as Map<String, dynamic>, series: true, status: ImportStatus.planned),
    ];
  }
}
