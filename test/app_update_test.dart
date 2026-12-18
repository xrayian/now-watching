import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:my_watch_history/data/sources/update_source.dart';
import 'package:my_watch_history/domain/app_update.dart';

Map<String, dynamic> release({String tag = 'v0.5.0', List<Map<String, dynamic>> assets = const []}) => {
  'tag_name': tag,
  'name': 'now Watching $tag',
  'body': '  Faster sync\r\nNew scores  ',
  'html_url': 'https://github.com/xrayian/now-watching/releases/tag/$tag',
  'published_at': '2026-12-18T10:00:00Z',
  'assets': assets,
};

void main() {
  group('isNewerVersion', () {
    test('compares numerically, not as text', () {
      expect(isNewerVersion('0.10.0', '0.9.1'), isTrue);
      expect(isNewerVersion('0.9.1', '0.10.0'), isFalse);
      expect(isNewerVersion('1.0.0', '0.99.99'), isTrue);
    });

    test('ignores a leading v and build metadata', () {
      expect(isNewerVersion('v0.5.0', '0.4.0'), isTrue);
      expect(isNewerVersion('v0.5.0', '0.5.0'), isFalse);
      expect(isNewerVersion('0.5.0+12', '0.5.0+9'), isFalse);
      expect(isNewerVersion('0.5.1+1', 'v0.5.0+30'), isTrue);
    });

    test('pads missing parts with zeros', () {
      expect(isNewerVersion('0.5', '0.5.0'), isFalse);
      expect(isNewerVersion('0.5.0.1', '0.5'), isTrue);
    });

    test('ranks a pre-release below its release', () {
      expect(isNewerVersion('0.5.0', '0.5.0-beta.2'), isTrue);
      expect(isNewerVersion('0.5.0-beta.2', '0.5.0'), isFalse);
      expect(isNewerVersion('0.5.0-beta.2', '0.4.9'), isTrue);
      expect(isNewerVersion('0.5.0-beta.10', '0.5.0-beta.2'), isTrue);
      expect(isNewerVersion('0.5.0-rc.1', '0.5.0-beta.9'), isTrue);
    });

    test('never reports an update for versions it cannot read', () {
      expect(isNewerVersion('latest', '0.4.0'), isFalse);
      expect(isNewerVersion('0.5.0', ''), isFalse);
    });
  });

  group('GitHubUpdateSource', () {
    test('prefers the first APK asset and cleans the release', () {
      final update = GitHubUpdateSource.parse(
        release(
          assets: [
            {'name': 'checksums.txt', 'browser_download_url': 'https://example.com/checksums.txt'},
            {'name': 'now-watching.APK', 'browser_download_url': 'https://example.com/app.apk'},
            {'name': 'other.apk', 'browser_download_url': 'https://example.com/other.apk'},
          ],
        ),
      )!;
      expect(update.version, '0.5.0');
      expect(update.notes, 'Faster sync\nNew scores');
      expect(update.downloadUrl, 'https://example.com/app.apk');
      expect(update.pageUrl, 'https://github.com/xrayian/now-watching/releases/tag/v0.5.0');
      expect(update.publishedAt, DateTime.utc(2026, 12, 18, 10));
    });

    test('falls back to the release page without an APK', () {
      final update = GitHubUpdateSource.parse(release())!;
      expect(update.downloadUrl, update.pageUrl);
    });

    test('returns the latest release from the API', () async {
      final source = GitHubUpdateSource(
        repo: 'xrayian/now-watching',
        client: MockClient((request) async {
          expect(request.url.path, '/repos/xrayian/now-watching/releases/latest');
          expect(request.headers['X-GitHub-Api-Version'], '2022-11-28');
          return http.Response(jsonEncode(release(tag: 'v0.6.0')), 200);
        }),
      );
      expect((await source.latest())?.version, '0.6.0');
    });

    test('returns null instead of throwing', () async {
      final missing = GitHubUpdateSource(
        repo: 'xrayian/now-watching',
        client: MockClient((_) async => http.Response('Not Found', 404)),
      );
      final broken = GitHubUpdateSource(
        repo: 'xrayian/now-watching',
        client: MockClient((_) async => throw http.ClientException('offline')),
      );
      final garbled = GitHubUpdateSource(
        repo: 'xrayian/now-watching',
        client: MockClient((_) async => http.Response('<html>', 200)),
      );
      expect(await missing.latest(), isNull);
      expect(await broken.latest(), isNull);
      expect(await garbled.latest(), isNull);
    });
  });
}
