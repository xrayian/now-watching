import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:http/http.dart' as http;

import '../data/cache/disk_cache.dart';

class DiskCachedImage extends ImageProvider<DiskCachedImage> {
  const DiskCachedImage(this.url);

  final String url;

  static final _cache = DiskCache('images');
  static final _client = http.Client();

  @override
  Future<DiskCachedImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<DiskCachedImage>(this);

  @override
  ImageStreamCompleter loadImage(DiskCachedImage key, ImageDecoderCallback decode) =>
      MultiFrameImageStreamCompleter(
        codec: _load(decode),
        scale: 1,
        debugLabel: url,
      );

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    final key = DiskCache.keyFor(url);
    final cached = await _cache.read(key);
    if (cached != null) {
      try {
        return await decode(await ui.ImmutableBuffer.fromUint8List(cached.bytes));
      } on Object {
        await _cache.remove(key);
      }
    }
    final uri = Uri.parse(url);
    final res = await _client.get(uri).timeout(const Duration(seconds: 20));
    if (res.statusCode != 200 || res.bodyBytes.isEmpty) {
      throw NetworkImageLoadException(statusCode: res.statusCode, uri: uri);
    }
    final codec = await decode(await ui.ImmutableBuffer.fromUint8List(res.bodyBytes));
    unawaited(_cache.write(key, res.bodyBytes));
    return codec;
  }

  @override
  bool operator ==(Object other) => other is DiskCachedImage && other.url == url;

  @override
  int get hashCode => url.hashCode;
}
