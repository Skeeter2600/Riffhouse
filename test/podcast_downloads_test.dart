import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:riffhouse/audio/audio_handler.dart';
import 'package:riffhouse/database/app_database.dart';
import 'package:riffhouse/models/daily_mix_config.dart';
import 'package:riffhouse/models/podcast_episode.dart';
import 'package:riffhouse/models/podcast_feed.dart';
import 'package:riffhouse/offline/connectivity_monitor.dart';
import 'package:riffhouse/offline/download_registry.dart';
import 'package:riffhouse/offline/offline_search.dart';
import 'package:riffhouse/offline/playability.dart';
import 'package:riffhouse/providers/auth_provider.dart';
import 'package:riffhouse/providers/library_provider.dart';
import 'package:riffhouse/providers/podcast_download_provider.dart';
import 'package:riffhouse/offline/podcast_download_store.dart';
import 'package:riffhouse/services/cache_service.dart';
import 'package:riffhouse/services/jellyfin_service.dart';
import 'package:riffhouse/services/playlist_service.dart';
import 'package:riffhouse/services/podcast_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Answers every download with a few bytes.
class _BytesAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    return ResponseBody.fromBytes(Uint8List.fromList([1, 2, 3, 4]), 200,
        headers: {
          Headers.contentLengthHeader: ['4'],
        });
  }

  @override
  void close({bool force = false}) {}
}

/// Fails the test if anything tries to reach the network.
class _NoHttp extends http.BaseClient {
  int calls = 0;
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    calls++;
    throw StateError('no HTTP call expected');
  }
}

/// A cache whose file deletion fails, as when the player still holds the file.
class _StuckCache extends CacheService {
  _StuckCache(super.db, {super.dio, super.audioDirectory});
  @override
  Future<void> deleteCachedTrack(String jellyfinId) async =>
      throw const FileSystemException('file in use');
}

/// Fails every download with [error], or hangs until cancelled.
class _FailingAdapter implements HttpClientAdapter {
  final DioException Function(RequestOptions) error;
  _FailingAdapter(this.error);
  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    throw error(options);
  }

  @override
  void close({bool force = false}) {}
}

class _HangingAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    await cancelFuture;
    throw DioException.requestCancelled(
        requestOptions: options, reason: 'cancelled');
  }

  @override
  void close({bool force = false}) {}
}

/// A real cache whose file deletion fails (a file the player still holds).
class _LockedFileCache extends CacheService {
  _LockedFileCache(super.db, {super.dio, super.audioDirectory});
  @override
  Future<void> deleteFile(File file) async =>
      throw const FileSystemException('file in use');
}

class _NoServer extends Fake implements MusicService {}

PodcastEpisode _ep(String guid, {String feed = 'f1', int day = 1}) =>
    PodcastEpisode(
      guid: guid,
      title: 'Episode $guid',
      description: 'd',
      streamUrl: 'http://x/$guid.mp3',
      pubDate: DateTime(2026, 1, day),
      imageUrl: '',
      duration: const Duration(minutes: 5),
      podcastFeedId: feed,
      podcastTitle: 'Feed',
      podcastPublisher: 'Pub',
    );

const _feed = PodcastFeed(
  id: 'f1',
  title: 'Feed',
  publisher: 'Pub',
  rssUrl: 'http://x/rss',
  imageUrl: '',
  description: '',
  category: 'News',
);

ConnectivityMonitor _noInternet() {
  final monitor = ConnectivityMonitor(
    probeServer: () async => false,
    checkInternet: () async => false,
    internetChanges: const Stream.empty(),
  );
  monitor.internetAvailable.value = false;
  return monitor;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late Directory dir;
  late CacheService cache;
  late PodcastDownloadStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    dir = await Directory.systemTemp.createTemp('riffhouse_podcast_');
    cache = CacheService(db,
        dio: Dio()..httpClientAdapter = _BytesAdapter(), audioDirectory: dir);
    store = PodcastDownloadStore(db, cache);
    PodcastDownloadStore.instance = store;
  });

  tearDown(() async {
    ConnectivityMonitor.instance?.dispose();
    ConnectivityMonitor.instance = null;
    await db.close();
    try {
      dir.deleteSync(recursive: true);
    } catch (_) {}
  });

  test('download stores the row and the file, and survives a reload',
      () async {
    expect(store.isDownloaded('g1'), isFalse);
    await store.download(_ep('g1'));
    expect(store.isDownloaded('g1'), isTrue);
    expect(cache.getCachedPathSync('podcast_g1'), isNotNull);
    expect(await db.getAllDownloadedEpisodes(), hasLength(1));

    final reloaded = PodcastDownloadStore(db, cache);
    await reloaded.load();
    expect(reloaded.isDownloaded('g1'), isTrue);
    expect(reloaded.all.single.title, 'Episode g1');
    expect(reloaded.all.single.duration, const Duration(minutes: 5));
  });

  test('a row without its file is not downloaded', () async {
    await store.download(_ep('g1'));
    File(cache.getCachedPathSync('podcast_g1')!).deleteSync();
    expect(store.isDownloaded('g1'), isFalse);
    expect(store.all, isEmpty);
  });

  test('delete removes the row and the file', () async {
    await store.download(_ep('g1'));
    final path = cache.getCachedPathSync('podcast_g1')!;
    await store.delete('g1');
    expect(store.isDownloaded('g1'), isFalse);
    expect(File(path).existsSync(), isFalse);
    expect(await db.getAllDownloadedEpisodes(), isEmpty);
  });

  test('episodesForFeed is newest first and only that feed', () async {
    await store.download(_ep('old', day: 1));
    await store.download(_ep('new', day: 9));
    await store.download(_ep('other', feed: 'f2'));
    expect(store.episodesForFeed('f1').map((e) => e.guid), ['new', 'old']);
    expect(store.all, hasLength(3));
  });

  test('revision changes on download and delete', () async {
    final seen = store.revision.value;
    await store.download(_ep('g1'));
    expect(store.revision.value, greaterThan(seen));
    final afterDownload = store.revision.value;
    await store.delete('g1');
    expect(store.revision.value, greaterThan(afterDownload));
  });

  test('no internet: fetchEpisodes returns downloaded episodes, no HTTP',
      () async {
    await store.download(_ep('g1'));
    await store.download(_ep('x', feed: 'f2'));
    ConnectivityMonitor.instance = _noInternet();

    final client = _NoHttp();
    final eps = await PodcastService(client: client).fetchEpisodes(_feed);
    expect(eps.map((e) => e.guid), ['g1']);
    expect(client.calls, 0);
  });

  test('audioSourcePathFor plays a downloaded podcast from its file',
      () async {
    await store.download(_ep('g1'));
    final track = _ep('g1').toJellyfinTrack();
    expect(track.streamUrl, isNotNull);
    expect(
        JellyfinAudioHandler.audioSourcePathFor(track, cache.getCachedPathSync),
        cache.getCachedPathSync('podcast_g1'));
    expect(
        JellyfinAudioHandler.audioSourcePathFor(
            _ep('g2').toJellyfinTrack(), cache.getCachedPathSync),
        isNull);
  });

  test('a finished episode is marked listened and its download deleted',
      () async {
    await store.download(_ep('g1'));
    final service = PodcastService();
    await service.markFinished('g1');
    expect(await service.getListenedEpisodes(), contains('g1'));
    expect(store.isDownloaded('g1'), isFalse);
    expect(await db.getAllDownloadedEpisodes(), isEmpty);
  });

  test('Playability counts a downloaded episode as playable with no internet',
      () async {
    await store.download(_ep('g1'));
    final p = buildPlayability(
        serverReachable: () => false, internetAvailable: () => false);
    expect(p.canPlay(_ep('g1').toJellyfinTrack()), isTrue);
    expect(p.canPlay(_ep('g2').toJellyfinTrack()), isFalse);
  });

  test('offline Daily Drive podcast slot contains a downloaded episode',
      () async {
    await store.download(_ep('g1'));
    SharedPreferences.setMockInitialValues({
      'subscribed_podcast_feeds':
          '[{"id":"f1","title":"Feed","publisher":"Pub","rssUrl":"http://x/rss",'
              '"imageUrl":"","description":"","category":"News"}]',
      'podcasts_cleared_defaults_v3': true,
    });
    ConnectivityMonitor.instance = _noInternet();

    final p = buildPlayability(
        serverReachable: () => false, internetAvailable: () => false);
    final result =
        await PlaylistService(db, _NoServer()).generateCustomDailyMix(
      config: DailyMixConfig(slots: [
        DailyMixSlotConfig(
          slotType: DailyMixSlotType.podcast,
          podcastSelectionType: PodcastSelectionType.anySubscribed,
          podcastCount: 1,
        ),
      ]),
      libraryTracks: const [],
      podcastService: PodcastService(client: _NoHttp()),
      canPlay: p.canPlay,
      offline: p.offline,
    );
    expect(result.map((t) => t.id), ['podcast_g1']);
  });

  test('delete bumps the revision only for a downloaded episode', () async {
    final seen = store.revision.value;
    await store.delete('never-downloaded');
    expect(store.revision.value, seen);
  });

  test('a failing file delete keeps the episode and does not escape '
      'markFinished', () async {
    final stuck = _StuckCache(db,
        dio: Dio()..httpClientAdapter = _BytesAdapter(), audioDirectory: dir);
    final s = PodcastDownloadStore(db, stuck);
    PodcastDownloadStore.instance = s;
    await s.download(_ep('g1'));
    await PodcastService().markFinished('g1'); // must not throw
    expect(await db.getAllDownloadedEpisodes(), hasLength(1));
    expect(s.revision.value, isNonZero);
  });

  test('a locked file leaves the episode downloaded and registered',
      () async {
    final locked = _LockedFileCache(db,
        dio: Dio()..httpClientAdapter = _BytesAdapter(), audioDirectory: dir);
    final s = PodcastDownloadStore(db, locked);
    PodcastDownloadStore.instance = s;
    await s.download(_ep('g1'));
    await expectLater(s.delete('g1'), throwsA(isA<FileSystemException>()));
    expect(s.isDownloaded('g1'), isTrue);
    expect(locked.getCachedPathSync('podcast_g1'), isNotNull);
    expect(await db.getAllDownloadedEpisodes(), hasLength(1));
    await PodcastService().markFinished('g1'); // does not throw either
    expect(s.isDownloaded('g1'), isTrue);
  });

  test('an episode downloaded again after being heard survives load',
      () async {
    SharedPreferences.setMockInitialValues({
      'listened_podcast_episodes': ['g1'],
    });
    await store.download(_ep('g1'));
    final fresh = PodcastDownloadStore(db, cache);
    await fresh.load();
    expect(fresh.isDownloaded('g1'), isTrue);
  });

  test('a delete that failed after finishing is retried on the next load',
      () async {
    final stuck = _StuckCache(db,
        dio: Dio()..httpClientAdapter = _BytesAdapter(), audioDirectory: dir);
    final s = PodcastDownloadStore(db, stuck);
    PodcastDownloadStore.instance = s;
    await s.download(_ep('g1'));
    await PodcastService().markFinished('g1');
    expect(await db.getAllDownloadedEpisodes(), hasLength(1));

    final fresh = PodcastDownloadStore(db, cache);
    await fresh.load();
    expect(fresh.all, isEmpty);
    expect(await db.getAllDownloadedEpisodes(), isEmpty);
    expect(cache.getCachedPathSync('podcast_g1'), isNull);
  });

  group('podcastDownloadProvider', () {
    ProviderContainer containerWith(HttpClientAdapter adapter) {
      final c = CacheService(db,
          dio: Dio()..httpClientAdapter = adapter, audioDirectory: dir);
      store = PodcastDownloadStore(db, c);
      PodcastDownloadStore.instance = store;
      DownloadRegistry.instance = DownloadRegistry(db, c);
      final container = ProviderContainer(
          overrides: [cacheServiceProvider.overrideWithValue(c)]);
      addTearDown(container.dispose);
      return container;
    }

    test('a failed download says why', () async {
      final container = containerWith(_FailingAdapter((o) => DioException(
          requestOptions: o, type: DioExceptionType.connectionError)));
      await container
          .read(podcastDownloadProvider.notifier)
          .download(_ep('g1'));
      final state = container.read(podcastDownloadProvider);
      expect(state.message, isNotNull);
      expect(state.downloading, isEmpty);
    });

    test('a cancelled download is silent', () async {
      final container = containerWith(_HangingAdapter());
      final notifier = container.read(podcastDownloadProvider.notifier);
      final running = notifier.download(_ep('g1'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      notifier.cancel('g1');
      await running;
      final state = container.read(podcastDownloadProvider);
      expect(state.message, isNull);
      expect(state.downloading, isEmpty);
    });
  });

  test('clearing all downloads also clears downloaded episodes', () async {
    await store.download(_ep('g1'));
    final container = ProviderContainer(
        overrides: [cacheServiceProvider.overrideWithValue(cache)]);
    addTearDown(container.dispose);
    await container.read(cachedTracksProvider.future);
    final seen = store.revision.value;
    await container.read(cachedTracksProvider.notifier).clearAll();
    expect(store.isDownloaded('g1'), isFalse);
    expect(store.all, isEmpty);
    expect(await db.getAllDownloadedEpisodes(), isEmpty);
    expect(store.revision.value, greaterThan(seen));
  });

  test('offline search inputs include downloaded episodes once', () {
    final downloaded = [_ep('g1'), _ep('g2')];
    final loaded = [_ep('g2'), _ep('g3')];
    final online = buildOfflineSearchInputs(
        downloadedTracks: const [],
        offlinePlaylists: const [],
        loadedFeedEpisodes: loaded,
        downloadedEpisodes: downloaded,
        internetAvailable: true);
    expect(online.episodes.map((e) => e.guid), ['g1', 'g2', 'g3']);
    final off = buildOfflineSearchInputs(
        downloadedTracks: const [],
        offlinePlaylists: const [],
        loadedFeedEpisodes: loaded,
        downloadedEpisodes: downloaded,
        internetAvailable: false);
    expect(off.episodes.map((e) => e.guid), ['g1', 'g2']);
  });
}
