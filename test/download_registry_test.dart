import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riffhouse/database/app_database.dart';
import 'package:riffhouse/models/jellyfin_models.dart';
import 'package:riffhouse/offline/app_image_cache.dart';
import 'package:riffhouse/offline/connectivity_monitor.dart';
import 'package:riffhouse/offline/download_registry.dart';
import 'package:riffhouse/providers/auth_provider.dart';
import 'package:riffhouse/providers/download_provider.dart';
import 'package:riffhouse/services/cache_service.dart';
import 'package:riffhouse/services/jellyfin_service.dart';
import 'package:riffhouse/services/offline_cache_interceptor.dart';
import 'package:riffhouse/services/subsonic_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Answers each request with a (status, JSON body) from the test.
class _Server implements HttpClientAdapter {
  (int, Object) Function(RequestOptions options) respond;
  _Server(this.respond);

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<List<int>>? requestStream, Future<void>? cancelFuture) async {
    final (status, body) = respond(options);
    return ResponseBody.fromString(jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

ConnectivityMonitor _monitor({required bool reachable}) => ConnectivityMonitor(
      probeServer: () async => reachable,
      checkInternet: () async => true,
      internetChanges: const Stream.empty(),
    )..serverReachable.value = reachable;

class _FakeService extends Fake implements MusicService {
  @override
  ServerType get type => ServerType.jellyfin;
  @override
  String get serverUrl => 'http://s';
  @override
  String get userId => 'u1';

  @override
  Future<List<JellyfinTrack>> getPlaylistTracks(String playlistId,
          {bool throwOnError = false}) async =>
      [];
}

void main() {
  late AppDatabase db;
  late Directory dir;
  late CacheService cache;
  late DownloadRegistry registry;

  Future<void> cacheFile(String id) async {
    final f = File('${dir.path}/$id.mp3')..writeAsBytesSync([1, 2, 3]);
    await db.upsertCachedTrack(CachedTracksCompanion(
      jellyfinId: Value(id),
      localPath: Value(f.path),
      sizeBytes: const Value(3),
      cachedAt: Value(DateTime.now()),
    ));
    await cache.init();
  }

  Future<void> setUp0(Map<String, Object> prefs) async {
    SharedPreferences.setMockInitialValues(prefs);
    db = AppDatabase.forTesting(NativeDatabase.memory());
    dir = Directory.systemTemp.createTempSync('registry_test');
    cache = CacheService(db, audioDirectory: dir);
    registry = DownloadRegistry(db, cache);
    await registry.load();
  }

  tearDown(() async {
    ConnectivityMonitor.instance = null;
    await db.close();
    dir.deleteSync(recursive: true);
  });

  test('reads existing prefs keys', () async {
    await setUp0({
      'pinned_track_ids_v1': ['a'],
      'downloaded_playlist_ids_v1': ['p1'],
      'downloaded_album_ids_v1': ['al'],
    });
    expect(registry.pinnedTrackIds, {'a'});
    expect(registry.downloadedPlaylistIds, {'p1'});
    expect(registry.downloadedAlbumIds, {'al'});
  });

  test('stream-cached files do not count as downloaded', () async {
    await setUp0({});
    await cacheFile('x');
    expect(registry.isTrackDownloaded('x'), isFalse);
  });

  test('tracks of a downloaded playlist count once its list is stored',
      () async {
    await setUp0({});
    await registry.setSets(playlists: {'p1'});
    await registry.storePlaylistTrackIds('p1', 'Road', ['t1']);
    await cacheFile('t1');
    expect(registry.isTrackDownloaded('t1'), isTrue);
    expect(registry.downloadedTrackIds, {'t1'});
    expect(registry.playlistTrackIds('p1'), ['t1']);
  });

  test('pinned track without a file is not downloaded', () async {
    await setUp0({});
    await registry.pinTracks(['a']);
    expect(registry.isTrackDownloaded('a'), isFalse);
  });

  test('downloaded playlist with no stored list contributes nothing',
      () async {
    await setUp0({});
    await registry.setSets(playlists: {'p1'});
    await cacheFile('t1');
    expect(registry.playlistTrackIds('p1'), isEmpty);
    expect(registry.isTrackDownloaded('t1'), isFalse);
    expect(registry.downloadedTrackIds, isEmpty);
  });

  test('downloaded check follows every registry change', () async {
    await setUp0({});
    await cacheFile('a');
    await cacheFile('t1');
    await cacheFile('t2');
    expect(registry.isTrackDownloaded('a'), isFalse);

    await registry.setSets(pinned: {'a'});
    expect(registry.isTrackDownloaded('a'), isTrue);
    await registry.pinTracks(['t2']);
    expect(registry.isTrackDownloaded('t2'), isTrue);
    await registry.setSets(pinned: {});
    expect(registry.isTrackDownloaded('a'), isFalse);
    expect(registry.isTrackDownloaded('t2'), isFalse);

    await registry.setSets(playlists: {'local_1'});
    expect(registry.isTrackDownloaded('t1'), isFalse);
    await registry.storePlaylistTrackIds('local_1', 'Road', ['t1']);
    expect(registry.isTrackDownloaded('t1'), isTrue);
    expect(registry.downloadedTrackIds, {'t1'});

    await registry.replacePlaylistId('local_1', 'srv1');
    expect(registry.isTrackDownloaded('t1'), isTrue);
    await registry.storePlaylistTrackIds('srv1', 'Road', ['t2']);
    expect(registry.isTrackDownloaded('t1'), isFalse);
    expect(registry.isTrackDownloaded('t2'), isTrue);

    await registry.forgetPlaylist('srv1');
    expect(registry.isTrackDownloaded('t2'), isFalse);

    // A reload from storage replaces everything held in memory.
    await registry.setSets(playlists: {'srv1'});
    await registry.storePlaylistTrackIds('srv1', 'Road', ['t2']);
    SharedPreferences.setMockInitialValues({});
    await registry.load();
    expect(registry.isTrackDownloaded('t2'), isFalse);
  });

  test('keyFor strips api_key and ApiKey only', () async {
    await setUp0({});
    const want = 'http://h/Items/a/Images/Primary?tag=x';
    expect(AppImageCache.keyFor('$want&api_key=t1'), want);
    expect(
        AppImageCache.keyFor('http://h/Items/a/Images/Primary?ApiKey=t2&tag=x'),
        want);
    expect(AppImageCache.keyFor('http://h/a?api_key=t'), 'http://h/a');
  });

  test('prune keeps podcast downloads and songs about to play', () async {
    await setUp0({});
    await registry.setSets(playlists: {'p1'});
    await cacheFile('podcast_g1');
    await cacheFile('streamed');
    await cacheFile('queued');
    cache.queuedIds = {'queued'};
    DownloadRegistry.instance = registry;
    ConnectivityMonitor.instance = _monitor(reachable: true);
    final container = ProviderContainer(overrides: [
      musicServiceProvider.overrideWithValue(_FakeService()),
      cacheServiceProvider.overrideWithValue(cache),
    ]);
    addTearDown(container.dispose);
    // Creating the notifier loads and prunes on its own; let that finish.
    final notifier = container.read(downloadProvider.notifier);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await notifier.pruneUnpinnedTracks();
    expect(cache.isTrackCachedSync('podcast_g1'), isTrue);
    expect(cache.isTrackCachedSync('queued'), isTrue);
    expect(cache.isTrackCachedSync('streamed'), isFalse);
    expect(registry.playlistTrackIds('p1'), isEmpty);
    expect(registry.playlistName('p1'), isNotNull);
  });

  group('prune with the server off', () {
    Future<DownloadNotifier> notifierFor(MusicService service) async {
      DownloadRegistry.instance = registry;
      final container = ProviderContainer(overrides: [
        musicServiceProvider.overrideWithValue(service),
        cacheServiceProvider.overrideWithValue(cache),
      ]);
      addTearDown(container.dispose);
      final notifier = container.read(downloadProvider.notifier);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      return notifier;
    }

    test('a cached playlist answer behind a 502 deletes nothing', () async {
      await setUp0({});
      final apiCache = Directory.systemTemp.createTempSync('api_cache_test');
      addTearDown(() {
        OfflineCacheInterceptor.cacheDirectory = null;
        apiCache.deleteSync(recursive: true);
      });
      OfflineCacheInterceptor.cacheDirectory = apiCache;
      OfflineCacheInterceptor.resetReachability();
      // The monitor has not noticed yet: only the live fetch can tell.
      ConnectivityMonitor.instance = _monitor(reachable: true);

      final server = _Server((_) => (200, {
            'Items': [
              {'Id': 't1', 'Name': 't1'}
            ]
          }));
      final service = JellyfinService(
          serverUrl: 'http://media',
          accessToken: 'tok',
          userId: 'u1',
          httpClientAdapter: server);
      // An old answer (only t1) sits in the offline cache.
      expect(await service.getPlaylistTracks('p1'), hasLength(1));

      await registry.setSets(playlists: {'p1'});
      await registry.storePlaylistTrackIds('p1', 'Road', ['t1', 't2']);
      await cacheFile('t1');
      await cacheFile('t2');
      await cacheFile('streamed');

      server.respond = (_) => (502, {'error': 'bad gateway'});
      final notifier = await notifierFor(service);
      expect(await notifier.pruneUnpinnedTracks(), 0);
      expect(cache.isTrackCachedSync('t2'), isTrue);
      expect(cache.isTrackCachedSync('streamed'), isTrue);
      expect(registry.playlistTrackIds('p1'), ['t1', 't2']);
    });

    test('the playlist fetch used for pruning never answers from the cache',
        () async {
      await setUp0({});
      final apiCache = Directory.systemTemp.createTempSync('api_cache_test');
      addTearDown(() {
        OfflineCacheInterceptor.cacheDirectory = null;
        apiCache.deleteSync(recursive: true);
      });
      OfflineCacheInterceptor.cacheDirectory = apiCache;
      for (final type in ServerType.values) {
        OfflineCacheInterceptor.resetReachability();
        final server = _Server((_) => (200, {
              'Items': [
                {'Id': 't1'}
              ],
              'subsonic-response': {
                'status': 'ok',
                'playlist': {
                  'entry': [
                    {'id': 't1'}
                  ]
                },
              },
            }));
        final MusicService service = type == ServerType.subsonic
            ? SubsonicService(
                serverUrl: 'http://media',
                accessToken: 'u:p',
                userId: 'u1',
                httpClientAdapter: server)
            : JellyfinService(
                type: type,
                serverUrl: 'http://media',
                accessToken: 'tok',
                userId: 'u1',
                httpClientAdapter: server);
        expect(await service.getPlaylistTracks('p1'), hasLength(1),
            reason: '$type');
        server.respond = (_) => (502, {'error': 'bad gateway'});
        // The ordinary fetch still falls back to the cache...
        expect(await service.getPlaylistTracks('p1'), hasLength(1),
            reason: '$type');
        // ...the live one does not.
        await expectLater(
            service.getPlaylistTracks('p1', throwOnError: true),
            throwsA(anything),
            reason: '$type');
      }
    });

    test('nothing is pruned while the server is unreachable', () async {
      await setUp0({});
      ConnectivityMonitor.instance = _monitor(reachable: false);
      await cacheFile('streamed');
      final notifier = await notifierFor(_FakeService());
      expect(await notifier.pruneUnpinnedTracks(), 0);
      expect(cache.isTrackCachedSync('streamed'), isTrue);
    });
  });

  group('notifier and registry', () {
    late ProviderContainer container;
    late DownloadNotifier notifier;

    Future<void> start() async {
      await setUp0({});
      DownloadRegistry.instance = registry;
      container = ProviderContainer(overrides: [
        musicServiceProvider.overrideWithValue(_FakeService()),
        cacheServiceProvider.overrideWithValue(cache),
      ]);
      addTearDown(container.dispose);
      notifier = container.read(downloadProvider.notifier);
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }

    JellyfinTrack track(String id) => JellyfinTrack(
          id: id,
          name: id,
          artists: const [],
          albumArtist: '',
          albumName: '',
          albumId: '',
          genres: const [],
          durationMs: 1,
          serverId: 's',
        );

    test('registry pins survive a notifier change', () async {
      await start();
      await registry.pinTracks(['direct']);
      await notifier.downloadSingleTrack(track('other'));
      expect(registry.pinnedTrackIds, {'direct', 'other'});
      expect(container.read(downloadProvider).pinnedTrackIds,
          {'direct', 'other'});
    });

    test('track added to a downloaded playlist counts right away', () async {
      await start();
      await registry.setSets(playlists: {'p1'});
      await registry.storePlaylistTrackIds('p1', 'Road', ['t1']);
      await cacheFile('t2');
      await notifier.onTrackAddedToPlaylist('p1', track('t2'));
      expect(registry.playlistTrackIds('p1'), ['t1', 't2']);
      expect(registry.isTrackDownloaded('t2'), isTrue);
    });

    test('track removed from a downloaded playlist stops counting', () async {
      await start();
      await registry.setSets(playlists: {'p1'});
      await registry.storePlaylistTrackIds('p1', 'Road', ['t1', 't2']);
      await cacheFile('t2');
      await notifier.onTrackRemovedFromPlaylist('p1', 't2');
      expect(registry.playlistTrackIds('p1'), ['t1']);
      expect(registry.isTrackDownloaded('t2'), isFalse);
    });
  });
}
