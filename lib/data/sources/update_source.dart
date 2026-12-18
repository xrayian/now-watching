import 'dart:convert';
import 'dart:io' show Platform;

import 'package:http/http.dart' as http;

import '../../domain/app_update.dart';

abstract interface class UpdateSource {
  Future<AppUpdate?> latest();
}

UpdateSource? updateSourceFor(String channel, {required String repo}) {
  if (!Platform.isAndroid) return null;
  return switch (channel) {
    '' || 'github' => GitHubUpdateSource(repo: repo),
    _ => null,
  };
}

class GitHubUpdateSource implements UpdateSource {
  GitHubUpdateSource({required String repo, http.Client? client})
    : _repo = repo,
      _client = client ?? http.Client();

  static const _timeout = Duration(seconds: 15);

  final String _repo;
  final http.Client _client;

  @override
  Future<AppUpdate?> latest() async {
    try {
      final res = await _client
          .get(
            Uri.https('api.github.com', '/repos/$_repo/releases/latest'),
            headers: const {
              'Accept': 'application/vnd.github+json',
              'X-GitHub-Api-Version': '2022-11-28',
            },
          )
          .timeout(_timeout);
      if (res.statusCode != 200) return null;
      final body = jsonDecode(utf8.decode(res.bodyBytes));
      return body is Map<String, dynamic> ? parse(body) : null;
    } on Exception {
      return null;
    }
  }

  static AppUpdate? parse(Map<String, dynamic> release) {
    final tag = release['tag_name'];
    final page = release['html_url'];
    if (tag is! String || tag.trim().isEmpty || page is! String) return null;
    final body = release['body'];
    final published = release['published_at'];
    return AppUpdate(
      version: tag.trim().replaceFirst(RegExp('^[vV]'), ''),
      notes: body is String ? body.replaceAll('\r\n', '\n').trim() : '',
      downloadUrl: _apkUrl(release['assets']) ?? page,
      pageUrl: page,
      publishedAt: published is String ? DateTime.tryParse(published) : null,
    );
  }

  static String? _apkUrl(Object? assets) {
    if (assets is! List<dynamic>) return null;
    for (final asset in assets) {
      if (asset is! Map<String, dynamic>) continue;
      final name = asset['name'];
      final url = asset['browser_download_url'];
      if (name is String && url is String && name.toLowerCase().endsWith('.apk')) {
        return url;
      }
    }
    return null;
  }
}
