import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../database/app_database.dart';
import '../models/podcast_episode.dart';
import '../services/cache_service.dart';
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
    revision.value++;
    if (ep.imageUrl.isNotEmpty) await AppImageCache.prefetch(ep.imageUrl);
  }

  Future<void> delete(String guid) async {
    _episodes.remove(guid);
    revision.value++;
    await cache.deleteCachedTrack(cacheId(guid));
    await db.deleteDownloadedEpisode(guid);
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
