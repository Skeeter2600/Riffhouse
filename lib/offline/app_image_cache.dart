import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Album and artist art that stays on disk for good, so downloaded music
/// still has its pictures when the server is gone.
class AppImageCache {
  /// Folder in the app's cache. PublicFileProvider.kt only lets Android Auto
  /// and the media controls read art from this one.
  static const folder = 'riffhouseImages';

  static final CacheManager manager = CacheManager(Config(
    folder,
    stalePeriod: const Duration(days: 3650),
    maxNrOfCacheObjects: 50000,
  ));

  static const _tokenParams = {'api_key', 'ApiKey'};

  /// [url] without its token, so a new sign-in does not orphan cached art.
  static String keyFor(String url) {
    final q = url.indexOf('?');
    if (q < 0) return url;
    final kept = url.substring(q + 1).split('&').where((pair) {
      if (pair.isEmpty) return false;
      final eq = pair.indexOf('=');
      return !_tokenParams.contains(eq < 0 ? pair : pair.substring(0, eq));
    });
    final query = kept.join('&');
    return query.isEmpty ? url.substring(0, q) : '${url.substring(0, q)}?$query';
  }

  /// Fetches [url] into the cache unless it is already there.
  static Future<void> prefetch(String url) async {
    try {
      final key = keyFor(url);
      if (await manager.getFileFromCache(key) != null) return;
      await manager.downloadFile(url, key: key);
    } catch (_) {
      // Art is a nicety; a failed fetch is retried on the next backfill.
    }
  }
}
