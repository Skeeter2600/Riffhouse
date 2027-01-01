import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../database/app_database.dart';
import '../models/podcast_episode.dart';
import '../services/cache_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/log.dart';
import 'app_image_cache.dart';

/// Podcast episodes the user downloaded. The audio goes through the shared
/// [CacheService] under `podcast_<guid>`; this store keeps the episode details
/// so they can be listed and played with no internet.
class PodcastDownloadStore {
  static late PodcastDownloadStore instance;

  final AppDatabase db;
  final CacheService cache;

  /// Bumped on every change.
  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  final Map<String, PodcastEpisode> _episodes = {};

  PodcastDownloadStore(this.db, this.cache);

  static String cacheId(String guid) => 'podcast_$guid';

  Future<void> load() async {
    _episodes
      ..clear()
      ..addEntries((await db.getAllDownloadedEpisodes()).map((r) => MapEntry(
          r.guid,
          PodcastEpisode(
            guid: r.guid,
            title: r.title,
            description: r.description,
            streamUrl: r.streamUrl,
            pubDate: r.pubDate,
            imageUrl: r.imageUrl,
            duration: Duration(milliseconds: r.durationMs),
            podcastFeedId: r.feedId,
            podcastTitle: r.podcastTitle,
            podcastPublisher: r.podcastPublisher,
          ))));
    revision.value++;
    await _retryPendingDeletes();
  }

  static const pendingDeletesKey = 'podcast_pending_deletes_v1';

  Future<Set<String>> _pending() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(pendingDeletesKey) ?? []).toSet();
  }

  Future<void> _setPending(Set<String> guids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(pendingDeletesKey, guids.toList());
  }

  /// Deletes a finished episode. If that fails the guid is remembered and the
  /// delete is retried at the next [load].
  Future<void> deleteFinished(String guid) async {
    try {
      await delete(guid);
    } catch (e) {
      logDebug('[PodcastDownloadStore] could not delete finished $guid: $e');
      try {
        await _setPending({...await _pending(), guid});
      } catch (e2) {
        logDebug('[PodcastDownloadStore] could not remember $guid: $e2');
      }
    }
  }

  Future<void> _retryPendingDeletes() async {
    final pending = await _pending();
    if (pending.isEmpty) return;
    for (final guid in pending.toList()) {
      try {
        await delete(guid);
        pending.remove(guid);
      } catch (e) {
        logDebug('[PodcastDownloadStore] retry of $guid failed: $e');
      }
    }
    await _setPending(pending);
  }

  /// The episode has a row and its audio file is on disk.
  bool isDownloaded(String guid) =>
      _episodes.containsKey(guid) &&
      cache.isTrackCachedSync(cacheId(guid));

  Future<void> download(
    PodcastEpisode ep, {
    void Function(double)? onProgress,
    CancelToken? cancelToken,
  }) async {
    await cache.downloadTrack(cacheId(ep.guid), ep.streamUrl,
        onProgress: onProgress, cancelToken: cancelToken);
    await db.upsertDownloadedEpisode(DownloadedEpisodesCompanion.insert(
      guid: ep.guid,
      feedId: ep.podcastFeedId,
      title: ep.title,
      description: ep.description,
      streamUrl: ep.streamUrl,
      imageUrl: ep.imageUrl,
      podcastTitle: ep.podcastTitle,
      podcastPublisher: ep.podcastPublisher,
      pubDate: ep.pubDate,
      durationMs: ep.duration.inMilliseconds,
      downloadedAt: DateTime.now(),
    ));
    _episodes[ep.guid] = ep;
    // Downloaded again on purpose: an earlier failed clean-up no longer applies.
    final pending = await _pending();
    if (pending.remove(ep.guid)) await _setPending(pending);
    revision.value++;
    if (ep.imageUrl.isNotEmpty) await AppImageCache.prefetch(ep.imageUrl);
  }

  /// Removes the file and the row, then forgets the episode. If the file
  /// cannot be deleted this throws and the episode stays downloaded (a later
  /// start retries once it is listened to).
  Future<void> delete(String guid) async {
    await cache.deleteCachedTrack(cacheId(guid));
    await db.deleteDownloadedEpisode(guid);
    if (_episodes.remove(guid) != null) revision.value++;
  }

  /// Forgets every downloaded episode (their files go with "clear all").
  Future<void> clearAll() async {
    for (final guid in _episodes.keys.toList()) {
      try {
        await cache.deleteCachedTrack(cacheId(guid));
      } catch (e) {
        logDebug('[PodcastDownloadStore] clear of $guid failed: $e');
      }
    }
    for (final row in await db.getAllDownloadedEpisodes()) {
      await db.deleteDownloadedEpisode(row.guid);
    }
    _episodes.clear();
    await _setPending({});
    revision.value++;
  }

  /// Downloaded episodes of one feed, newest first.
  List<PodcastEpisode> episodesForFeed(String feedId) => all
      .where((e) => e.podcastFeedId == feedId)
      .toList();

  /// Every downloaded episode, newest first.
  List<PodcastEpisode> get all => _episodes.values
      .where((e) => isDownloaded(e.guid))
      .toList()
    ..sort((a, b) => b.pubDate.compareTo(a.pubDate));
}
