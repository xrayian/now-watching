import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

class CachedBytes {
  const CachedBytes(this.bytes, this.age);

  final Uint8List bytes;
  final Duration age;
}

class DiskCache {
  DiskCache(this.folder, {this.maxBytes = 200 * 1024 * 1024});

  final String folder;
  final int maxBytes;
  Future<Directory?>? _dir;
  bool _trimmed = false;

  Future<Directory?> _root() => _dir ??= _open();

  Future<Directory?> _open() async {
    try {
      final base = await getApplicationCacheDirectory();
      final dir = Directory('${base.path}/$folder');
      await dir.create(recursive: true);
      return dir;
    } on Exception {
      return null;
    }
  }

  static String keyFor(String input) {
    var a = 0x811c9dc5;
    var b = 0x9e3779b9 ^ input.length;
    for (final c in utf8.encode(input)) {
      a = ((a ^ c) * 0x01000193) & 0xffffffff;
      b = (((b ^ c) * 0x5bd1e995) + 0x7f4a7c15) & 0xffffffff;
    }
    return '${a.toRadixString(16).padLeft(8, '0')}${b.toRadixString(16).padLeft(8, '0')}';
  }

  Future<CachedBytes?> read(String key) async {
    final dir = await _root();
    if (dir == null) return null;
    final file = File('${dir.path}/$key');
    try {
      final stat = await file.stat();
      if (stat.type == FileSystemEntityType.notFound) return null;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) return null;
      return CachedBytes(bytes, DateTime.now().difference(stat.modified));
    } on FileSystemException {
      return null;
    }
  }

  Future<void> write(String key, List<int> bytes) async {
    final dir = await _root();
    if (dir == null) return;
    try {
      final temp = File('${dir.path}/$key.part');
      await temp.writeAsBytes(bytes, flush: true);
      await temp.rename('${dir.path}/$key');
    } on FileSystemException {
      return;
    }
    if (!_trimmed) {
      _trimmed = true;
      unawaited(_trim(dir));
    }
  }

  Future<void> remove(String key) async {
    final dir = await _root();
    if (dir == null) return;
    try {
      await File('${dir.path}/$key').delete();
    } on FileSystemException {
      return;
    }
  }

  Future<void> _trim(Directory dir) async {
    try {
      final files = <(File, FileStat)>[];
      var total = 0;
      await for (final entity in dir.list()) {
        if (entity is! File) continue;
        final stat = await entity.stat();
        total += stat.size;
        files.add((entity, stat));
      }
      if (total <= maxBytes) return;
      files.sort((a, b) => a.$2.modified.compareTo(b.$2.modified));
      for (final (file, stat) in files) {
        if (total <= maxBytes * 0.8) break;
        await file.delete();
        total -= stat.size;
      }
    } on FileSystemException {
      return;
    }
  }
}
