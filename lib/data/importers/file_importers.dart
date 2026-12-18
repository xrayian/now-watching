import 'dart:convert';
import 'dart:io';

import '../../domain/import_entry.dart';

List<List<String>> parseCsv(String text) {
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var quoted = false;
  var i = 0;
  final input = text.startsWith('\uFEFF') ? text.substring(1) : text;
  while (i < input.length) {
    final c = input[i];
    if (quoted) {
      if (c == '"') {
        if (i + 1 < input.length && input[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          quoted = false;
        }
      } else {
        field.write(c);
      }
    } else if (c == '"') {
      quoted = true;
    } else if (c == ',') {
      row.add(field.toString());
      field.clear();
    } else if (c == '\n' || c == '\r') {
      if (c == '\r' && i + 1 < input.length && input[i + 1] == '\n') i++;
      row.add(field.toString());
      field.clear();
      if (row.any((f) => f.isNotEmpty)) rows.add(row);
      row = <String>[];
    } else {
      field.write(c);
    }
    i++;
  }
  row.add(field.toString());
  if (row.any((f) => f.isNotEmpty)) rows.add(row);
  return rows;
}

String decodeText(List<int> bytes) {
  final raw = bytes.length > 2 && bytes[0] == 0x1f && bytes[1] == 0x8b
      ? gzip.decode(bytes)
      : bytes;
  return utf8.decode(raw, allowMalformed: true);
}

List<Map<String, String>> _records(String text) {
  final rows = parseCsv(text);
  if (rows.length < 2) return const [];
  final header = [for (final h in rows.first) h.trim()];
  return [
    for (final r in rows.skip(1))
      {for (var i = 0; i < header.length && i < r.length; i++) header[i]: r[i].trim()},
  ];
}

List<ImportEntry> imdbEntries(String text) {
  final records = _records(text);
  if (records.isEmpty || !records.first.containsKey('Const')) {
    throw const ImportException('This doesn’t look like an IMDb ratings or watchlist export.');
  }
  final rated = records.first.containsKey('Your Rating');
  final out = <ImportEntry>[];
  for (final r in records) {
    final id = r['Const'] ?? '';
    final type = (r['Title Type'] ?? '').toLowerCase();
    if (!id.startsWith('tt') || type.contains('episode')) continue;
    final series = type.contains('series');
    out.add(
      ImportEntry(
        name: r['Title'] ?? r['Original Title'] ?? id,
        year: r['Year'] ?? '',
        series: series,
        imdbId: id,
        status: rated ? ImportStatus.watched : ImportStatus.planned,
        score: double.tryParse(r['Your Rating'] ?? '') ?? 0,
      ),
    );
  }
  return out;
}

List<ImportEntry> letterboxdEntries(String text, {required String fileName}) {
  final records = _records(text);
  if (records.isEmpty || !records.first.containsKey('Name') || !records.first.containsKey('Year')) {
    throw const ImportException(
      'Choose watched.csv, ratings.csv, diary.csv or watchlist.csv from your Letterboxd export.',
    );
  }
  final watchlist = fileName.toLowerCase().contains('watchlist');
  return [
    for (final r in records)
      if ((r['Name'] ?? '').isNotEmpty)
        ImportEntry(
          name: r['Name']!,
          year: r['Year'] ?? '',
          series: false,
          status: watchlist ? ImportStatus.planned : ImportStatus.watched,
          score: (double.tryParse(r['Rating'] ?? '') ?? 0) * 2,
        ),
  ];
}

ImportStatus malStatus(String raw) => switch (raw.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '')) {
  'completed' => ImportStatus.watched,
  'watching' => ImportStatus.watching,
  'onhold' => ImportStatus.paused,
  'dropped' => ImportStatus.dropped,
  _ => ImportStatus.planned,
};

List<ImportEntry> malExportEntries(String xml) {
  if (!xml.contains('<myanimelist>')) {
    throw const ImportException('This doesn’t look like a MyAnimeList anime list export.');
  }
  String? tag(String block, String name) {
    final m = RegExp('<$name>(.*?)</$name>', dotAll: true).firstMatch(block);
    if (m == null) return null;
    final value = m.group(1)!.trim();
    final cdata = RegExp(r'^<!\[CDATA\[(.*)\]\]>$', dotAll: true).firstMatch(value);
    return _unescape(cdata?.group(1) ?? value).trim();
  }

  final out = <ImportEntry>[];
  for (final m in RegExp(r'<anime>(.*?)</anime>', dotAll: true).allMatches(xml)) {
    final block = m.group(1)!;
    final name = tag(block, 'series_title');
    if (name == null || name.isEmpty) continue;
    final type = (tag(block, 'series_type') ?? '').toLowerCase();
    out.add(
      ImportEntry(
        name: name,
        series: type != 'movie',
        anime: true,
        status: malStatus(tag(block, 'my_status') ?? ''),
        progress: int.tryParse(tag(block, 'my_watched_episodes') ?? '') ?? 0,
        score: double.tryParse(tag(block, 'my_score') ?? '') ?? 0,
      ),
    );
  }
  return out;
}

String _unescape(String s) => s
    .replaceAll('&quot;', '"')
    .replaceAll('&apos;', "'")
    .replaceAll('&#039;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&amp;', '&');
