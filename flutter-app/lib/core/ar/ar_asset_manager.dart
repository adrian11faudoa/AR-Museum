import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';

class ArAssetInfo {
  final String s3Key;
  final String cdnUrl;
  final int?   fileSize;
  const ArAssetInfo({required this.s3Key, required this.cdnUrl, this.fileSize});
}

/// Downloads and caches AR assets locally for offline use.
/// Thread-safe: prevents duplicate concurrent downloads.
class ARAssetManager {
  ARAssetManager._();
  static final ARAssetManager instance = ARAssetManager._();

  final _dio             = Dio();
  final _inProgress      = <String>{};

  /// Returns local file path, downloading if necessary.
  Future<String> ensureDownloaded(ArAssetInfo asset) async {
    final localPath = await _localPath(asset.s3Key);
    if (await File(localPath).exists()) return localPath;
    if (_inProgress.contains(asset.s3Key)) {
      await _waitForDownload(localPath);
      return localPath;
    }
    _inProgress.add(asset.s3Key);
    try {
      await Directory(File(localPath).parent.path).create(recursive: true);
      await _dio.download(
        asset.cdnUrl, localPath,
        options: Options(receiveTimeout: const Duration(seconds: 120)),
      );
      _trackAsset(asset.s3Key, localPath, asset.fileSize ?? 0);
    } finally {
      _inProgress.remove(asset.s3Key);
    }
    return localPath;
  }

  /// Pre-fetch all assets for a museum visit (called at entry, on Wi-Fi).
  Future<void> prefetch(
    List<ArAssetInfo> assets, {
    void Function(int done, int total)? onProgress,
  }) async {
    int done = 0;
    const batch = 3;
    for (var i = 0; i < assets.length; i += batch) {
      await Future.wait(assets.skip(i).take(batch).map((a) async {
        await ensureDownloaded(a);
        onProgress?.call(++done, assets.length);
      }));
    }
  }

  /// Prune LRU cache to stay under [maxCacheMB].
  Future<void> pruneCache({int maxCacheMB = 500}) async {
    final box     = Hive.box<String>('offline_content');
    final entries = box.keys
      .where((k) => (k as String).startsWith('asset:'))
      .map((k) {
        final parts = box.get(k as String)?.split('|') ?? ['', '0', ''];
        return _CacheEntry(key: k, path: parts[0], size: int.tryParse(parts[1]) ?? 0, ts: parts[2]);
      })
      .toList()
      ..sort((a, b) => b.ts.compareTo(a.ts));

    int total = 0;
    for (final e in entries) {
      total += e.size;
      if (total > maxCacheMB * 1024 * 1024) {
        final f = File(e.path);
        if (await f.exists()) await f.delete();
        box.delete(e.key);
      }
    }
  }

  Future<String> _localPath(String s3Key) async {
    final dir  = await getApplicationDocumentsDirectory();
    final safe = s3Key.replaceAll('/', '_').replaceAll(' ', '_');
    return '${dir.path}/ar_cache/$safe';
  }

  void _trackAsset(String key, String path, int size) {
    Hive.box<String>('offline_content')
      .put('asset:$key', '$path|$size|${DateTime.now().toIso8601String()}');
  }

  Future<void> _waitForDownload(String path, {int maxMs = 30000}) async {
    final deadline = DateTime.now().add(Duration(milliseconds: maxMs));
    while (DateTime.now().isBefore(deadline)) {
      if (await File(path).exists()) return;
      await Future.delayed(const Duration(milliseconds: 250));
    }
  }
}

class _CacheEntry {
  final String key, path, ts;
  final int size;
  const _CacheEntry({required this.key, required this.path, required this.size, required this.ts});
}
