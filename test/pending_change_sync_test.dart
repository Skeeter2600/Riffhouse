import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riffhouse/database/app_database.dart';
import 'package:riffhouse/models/jellyfin_models.dart';
import 'package:riffhouse/offline/connectivity_monitor.dart';
import 'package:riffhouse/offline/download_registry.dart';
import 'package:riffhouse/offline/pending_change_sync.dart';
import 'package:riffhouse/offline/playability.dart';
import 'package:riffhouse/providers/auth_provider.dart';
import 'package:riffhouse/providers/download_provider.dart';
import 'package:riffhouse/services/cache_service.dart';
import 'package:riffhouse/services/favorites_store.dart';
import 'package:riffhouse/services/jellyfin_service.dart';
import 'package:riffhouse/services/playlist_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Records every server call. Each behaviour can be swapped per test.
class _FakeServer extends Fake implements MusicService {
  _FakeServer([this.userId = 'u1']);

  final calls = <String>[];
  int createCount = 0;
  bool reachable = true;
  String? Function(String name, List<String> ids) onCreate = (_, __) => 'srv1';
  bool Function(String playlistId, String trackId) onAdd = (_, __) => true;
  bool Function(String playlistId, String trackId) onRemove = (_, __) => true;
  bool Function(String trackId, bool value) onFavorite = (_, __) => true;
  final Set<String> serverLikes = {};
  final Map<String, List<String>> serverPlaylists = {};

  @override
  ServerType get type => ServerType.jellyfin;
  @override
  String get serverUrl => 'http://s';
  @override
  String get accessToken => 'token';
  @override
  final String userId;
  @override
  bool get isSignedIn => true;

  @override
  Future<bool> isReachable() async => reachable;

  SessionStatus session = SessionStatus.valid;
  bool? Function(String playlistId) exists = (_) => true;

  @override
  Future<SessionStatus> checkSession() async => session;

  @override
  Future<bool?> playlistExists(String playlistId) async {
    calls.add('exists:$playlistId');
    return exists(playlistId);
  }

  /// Null (fetch failed) unless the playlist is in [serverPlaylists].
  @override
  Future<List<String>?> livePlaylistTrackIds(String playlistId) async {
    calls.add('tracks:$playlistId');
    final ids = serverPlaylists[playlistId];
    return ids == null ? null : List.of(ids);
  }

  @override
  Future<String?> createPlaylist(String name, List<String> trackIds) async {
    calls.add('create:$name:${trackIds.join(',')}');
    createCount++;
    return onCreate(name, trackIds);
  }

  @override
  Future<bool> addTrackToPlaylist(String playlistId, String trackId) async {
    calls.add('add:$playlistId:$trackId');
    return onAdd(playlistId, trackId);
  }

  @override
  Future<bool> removeTrackFromPlaylist(
      String playlistId, String trackId) async {
    calls.add('remove:$playlistId:$trackId');
    return onRemove(playlistId, trackId);
  }

  @override
  Future<bool> setFavorite(String trackId, bool favorite) async {
    calls.add('favorite:$trackId:$favorite');
    final ok = onFavorite(trackId, favorite);
    if (ok) favorite ? serverLikes.add(trackId) : serverLikes.remove(trackId);
    return ok;
  }

  @override
  Future<Set<String>?> getFavoriteTrackIds() async =>
      reachable ? {...serverLikes} : null;

  @override
  Future<List<JellyfinTrack>> getPlaylistTracks(String playlistId,
      {bool throwOnError = false}) async {
    if (!serverPlaylists.containsKey(playlistId) && throwOnError) {
      throw StateError('no such playlist');
    }
    return [for (final id in serverPlaylists[playlistId] ?? []) _track(id)];
  }
}

JellyfinTrack _track(String id) => JellyfinTrack(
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

/// The v3 schema, as the generated code for schemaVersion 3 created it.
const _v3Schema = [
  'CREATE TABLE IF NOT EXISTS "cached_tracks" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "jellyfin_id" TEXT NOT NULL UNIQUE, "local_path" TEXT NOT NULL, "size_bytes" INTEGER NOT NULL, "cached_at" INTEGER NOT NULL);',
  'CREATE TABLE IF NOT EXISTS "playback_records" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "jellyfin_id" TEXT NOT NULL UNIQUE, "play_count" INTEGER NOT NULL DEFAULT 0, "skip_count" INTEGER NOT NULL DEFAULT 0, "last_played_at" INTEGER NOT NULL);',
  'CREATE TABLE IF NOT EXISTS "local_playlists" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "jellyfin_id" TEXT NOT NULL UNIQUE, "name" TEXT NOT NULL, "track_ids_json" TEXT NOT NULL, "last_synced_at" INTEGER NOT NULL);',
  'CREATE TABLE IF NOT EXISTS "server_configs" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "server_url" TEXT NOT NULL, "user_id" TEXT NOT NULL, "username" TEXT NOT NULL, "access_token" TEXT NOT NULL, "server_type" TEXT NOT NULL DEFAULT \'jellyfin\');',
  'CREATE TABLE IF NOT EXISTS "local_tracks" ("id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, "jellyfin_id" TEXT NOT NULL UNIQUE, "name" TEXT NOT NULL, "artists_json" TEXT NOT NULL, "album_artist" TEXT NOT NULL, "album_id" TEXT NOT NULL, "album_name" TEXT NOT NULL, "genres_json" TEXT NOT NULL, "duration_ms" INTEGER NOT NULL, "server_id" TEXT NOT NULL, "image_tag" TEXT NULL, "date_created" INTEGER NULL);',
];

const _v3Rows = [
  "INSERT INTO cached_tracks (jellyfin_id, local_path, size_bytes, cached_at) VALUES ('c1', '/x/c1.mp3', 10, 1700000000);",
  "INSERT INTO playback_records (jellyfin_id, play_count, skip_count, last_played_at) VALUES ('t1', 42, 3, 1700000000);",
  "INSERT INTO playback_records (jellyfin_id, play_count, skip_count, last_played_at) VALUES ('t2', 7, 0, 1700000500);",
  "INSERT INTO local_playlists (jellyfin_id, name, track_ids_json, last_synced_at) VALUES ('p1', 'Road', '[\"t1\",\"t2\"]', 1700000000);",
  "INSERT INTO server_configs (server_url, user_id, username, access_token, server_type) VALUES ('http://s', 'u1', 'ana', 'tok', 'subsonic');",
  "INSERT INTO local_tracks (jellyfin_id, name, artists_json, album_artist, album_id, album_name, genres_json, duration_ms, server_id, image_tag, date_created) VALUES ('t1', 'Song', '[\"A\"]', 'A', 'al1', 'Album', '[\"Rock\"]', 1000, 's', NULL, NULL);",
];

void main() {
  late AppDatabase db;
  late Directory dir;
  late CacheService cache;
  late DownloadRegistry registry;
  late _FakeServer server;
  late PlaylistService playlists;
  var offline = false;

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

  /// The queue as `[kind, payload]` pairs, oldest first.
  Future<List<List<Object>>> pending() async => [
        for (final c in await db.getPendingChanges())
          [c.kind, jsonDecode(c.payloadJson) as Map<String, dynamic>],
      ];

  List<String> storedList(LocalPlaylist? row) =>
      List<String>.from(jsonDecode(row!.trackIdsJson) as List);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    dir = Directory.systemTemp.createTempSync('pending_test');
    cache = CacheService(db, audioDirectory: dir);
    registry = DownloadRegistry(db, cache);
    await registry.load();
    DownloadRegistry.instance = registry;
    offline = false;
    Playability.instance = Playability(
      serverReachable: () => !offline,
      internetAvailable: () => true,
      isTrackDownloaded: registry.isTrackDownloaded,
      isEpisodeDownloaded: (_) => false,
    );
    server = _FakeServer();
    playlists = PlaylistService(db, server);
    FavoritesStore.pendingDb = db;
    FavoritesStore.isOffline = () => offline;
    await FavoritesStore.load(server);
  });

  tearDown(() async {
    FavoritesStore.pendingDb = null;
    FavoritesStore.isOffline = () => false;
    await db.close();
    dir.deleteSync(recursive: true);
  });

  test('migration from v3 keeps existing rows and adds the new tables',
      () async {
    // A second, separate in-memory database next to the one from setUp.
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    addTearDown(
        () => driftRuntimeOptions.dontWarnAboutMultipleDatabases = false);
    final old = AppDatabase.forTesting(NativeDatabase.memory(setup: (raw) {
      // Only build the v3 file the first time (user_version 0 = fresh).
      final version = raw.select('PRAGMA user_version').first.values.first;
      if (version == 0) {
        for (final sql in [..._v3Schema, ..._v3Rows]) {
          raw.execute(sql);
        }
        raw.execute('PRAGMA user_version = 3');
      }
    }));
    addTearDown(old.close);

    expect(await old.getAllCachedTracks(), hasLength(1));
    final plays = await old.getAllPlaybackRecords();
    expect(plays, hasLength(2));
    expect(plays.firstWhere((p) => p.jellyfinId == 't1').playCount, 42);
    expect(plays.firstWhere((p) => p.jellyfinId == 't1').skipCount, 3);
    expect(plays.firstWhere((p) => p.jellyfinId == 't2').playCount, 7);
    final pl = await old.getLocalPlaylist('p1');
    expect(pl!.name, 'Road');
    expect(storedList(pl), ['t1', 't2']);
    final config = await old.getServerConfig();
    expect(config!.username, 'ana');
    expect(config.serverType, 'subsonic');
    expect(await old.getAllLocalTracks(), hasLength(1));

    // The new table exists and works.
    expect(await old.getPendingChanges(), isEmpty);
    final id = await old.addPendingChange(
        'favorite', {'trackId': 't1', 'value': true},
        owner: 'jellyfin|http://s/|u1');
    expect((await old.getPendingChanges()).single.id, id);
    final version = await old
        .customSelect('PRAGMA user_version')
        .map((r) => r.data.values.first)
        .getSingle();
    expect(version, 7);

    // And the plays log.
    expect(await old.getAllPlays(), isEmpty);
    await old.addPlay('t1', DateTime(2026, 11, 1));
    expect(await old.getAllPlays(), hasLength(1));

    // So does the podcast download table.
    expect(await old.getAllDownloadedEpisodes(), isEmpty);
    await old.upsertDownloadedEpisode(DownloadedEpisodesCompanion.insert(
      guid: 'g1',
      feedId: 'f',
      title: 'T',
      description: '',
      streamUrl: 'http://x/e.mp3',
      imageUrl: '',
      podcastTitle: 'P',
      podcastPublisher: 'Pub',
      pubDate: DateTime(2026),
      durationMs: 1,
      downloadedAt: DateTime(2026),
    ));
    expect((await old.getAllDownloadedEpisodes()).single.guid, 'g1');
    // ...and nothing from the old tables was touched by creating it.
    expect(await old.getAllPlaybackRecords(), hasLength(2));
  });

  test('offline create, add, remove are applied locally and queued in order',
      () async {
    offline = true;
    final id = await playlists.createPlaylistOnServer('Road', ['t1']);
    expect(id, startsWith('local_'));
    expect(storedList(await db.getLocalPlaylist(id!)), ['t1']);
    expect(registry.downloadedPlaylistIds, contains(id));
    expect(registry.playlistTrackIds(id), ['t1']);
    expect(registry.pinnedTrackIds, contains('t1'));

    expect(await playlists.addTrackToPlaylist(id, 't2'), isTrue);
    expect(await playlists.removeTrackFromPlaylist(id, 't1'), isTrue);
    expect(storedList(await db.getLocalPlaylist(id)), ['t2']);
    expect(registry.playlistTrackIds(id), ['t2']);

    expect(server.calls, isEmpty);
    expect(await pending(), [
      ['createPlaylist', {'localId': id, 'name': 'Road', 'trackIds': ['t1']}],
      ['addTrack', {'playlistId': id, 'trackId': 't2'}],
      ['removeTrack', {'playlistId': id, 'trackId': 't1'}],
    ]);
  });

  test('a playlist created online with a local id stays queued', () async {
    offline = true;
    final id = await playlists.createPlaylistOnServer('Road', ['t1']);
    offline = false;
    // Still only on this device: the edit must follow the create.
    expect(await playlists.addTrackToPlaylist(id!, 't2'), isTrue);
    await PendingChangeSync.flush(server, db);
    expect(server.calls, ['create:Road:t1', 'add:srv1:t2']);
  });

  test('flush creates the playlist once and redirects later edits to the '
      'server id', () async {
    offline = true;
    final id = await playlists.createPlaylistOnServer('Road', ['t1']);
    await playlists.addTrackToPlaylist(id!, 't2');
    await playlists.removeTrackFromPlaylist(id, 't1');
    offline = false;

    await PendingChangeSync.flush(server, db);
    expect(server.calls, ['create:Road:t1', 'add:srv1:t2', 'remove:srv1:t1']);
    expect(await pending(), isEmpty);
    expect(await db.getLocalPlaylist(id), isNull);
    expect(storedList(await db.getLocalPlaylist('srv1')), ['t2']);
    expect(registry.downloadedPlaylistIds, contains('srv1'));
    expect(registry.downloadedPlaylistIds, isNot(contains(id)));
    expect(registry.playlistTrackIds('srv1'), ['t2']);

    // Running again sends nothing.
    await PendingChangeSync.flush(server, db);
    expect(server.createCount, 1);
    // An edit through the old local id now goes to the server playlist.
    expect(await playlists.addTrackToPlaylist(id, 't3'), isTrue);
    expect(server.calls.last, 'add:srv1:t3');
  });

  test('flush that fails halfway does not create the playlist twice',
      () async {
    offline = true;
    final id = await playlists.createPlaylistOnServer('Road', ['t1']);
    await playlists.addTrackToPlaylist(id!, 't2');
    await playlists.removeTrackFromPlaylist(id, 't1');
    offline = false;

    server.onAdd = (_, __) => throw StateError('server unreachable');
    await PendingChangeSync.flush(server, db);
    expect(server.createCount, 1);
    expect((await pending()).map((p) => p[0]), ['addTrack', 'removeTrack']);
    expect(((await pending()).first[1] as Map)['playlistId'], 'srv1');

    server.onAdd = (_, __) => true;
    await PendingChangeSync.flush(server, db);
    expect(server.createCount, 1);
    expect(server.calls.where((c) => c.startsWith('add:')), [
      'add:srv1:t2',
      'add:srv1:t2',
    ]);
    expect(server.calls.last, 'remove:srv1:t1');
    expect(await pending(), isEmpty);
  });

  group('a refused change', () {
    setUp(() async {
      offline = true;
      await playlists.addTrackToPlaylist('p1', 't1');
      offline = false;
      server.onAdd = (_, __) => false;
    });

    test('is kept when the session is not valid', () async {
      server.session = SessionStatus.unauthorized;
      server.exists = (_) => false;
      await PendingChangeSync.flush(server, db);
      expect(await pending(), hasLength(1));
    });

    test('is kept when the playlist still exists without the track',
        () async {
      server.serverPlaylists['p1'] = ['t0'];
      await PendingChangeSync.flush(server, db);
      expect(server.calls, contains('tracks:p1'));
      expect(await pending(), hasLength(1));
    });

    test('is kept when the playlist tracks cannot be read', () async {
      await PendingChangeSync.flush(server, db);
      expect(await pending(), hasLength(1));
    });

    test('is dropped when the track is already in the playlist', () async {
      server.serverPlaylists['p1'] = ['t0', 't1'];
      await PendingChangeSync.flush(server, db);
      expect(await pending(), isEmpty);
    });

    test('is kept when it is unknown whether the playlist exists', () async {
      server.exists = (_) => null;
      await PendingChangeSync.flush(server, db);
      expect(await pending(), hasLength(1));
    });

    test('is dropped once the playlist is confirmed gone', () async {
      server.exists = (id) => id != 'p1';
      await PendingChangeSync.flush(server, db);
      expect(server.calls, contains('exists:p1'));
      expect(await pending(), isEmpty);
    });

    test('stops the flush when kept', () async {
      offline = true;
      await FavoritesStore.setFavorite(server, 't2', true);
      offline = false;
      await PendingChangeSync.flush(server, db);
      expect(server.calls.where((c) => c.startsWith('favorite')), isEmpty);
      expect(await pending(), hasLength(2));
    });
  });

  group('a refused remove', () {
    setUp(() async {
      offline = true;
      await playlists.removeTrackFromPlaylist('p2', 't3');
      await FavoritesStore.setFavorite(server, 't4', true);
      offline = false;
      server.onRemove = (_, __) => false;
    });

    test('of a track no longer in the playlist is dropped and the flush '
        'goes on', () async {
      server.serverPlaylists['p2'] = ['t1'];
      await PendingChangeSync.flush(server, db);
      expect(server.calls.last, 'favorite:t4:true');
      expect(await pending(), isEmpty);
    });

    test('of a track still in the playlist is kept and stops the flush',
        () async {
      server.serverPlaylists['p2'] = ['t1', 't3'];
      await PendingChangeSync.flush(server, db);
      expect(server.calls.where((c) => c.startsWith('favorite')), isEmpty);
      expect((await pending()).map((p) => p[0]), ['removeTrack', 'favorite']);
    });
  });

  test('a like the server refuses is kept, even with a valid session',
      () async {
    offline = true;
    await FavoritesStore.setFavorite(server, 't1', true);
    offline = false;
    server.onFavorite = (_, __) => false;
    await PendingChangeSync.flush(server, db);
    expect(await pending(), hasLength(1));
    expect(FavoritesStore.isFavorite('t1'), isTrue);
  });

  test('an edit queued while the playlist is being created reaches the '
      'server playlist', () async {
    offline = true;
    final id = await playlists.createPlaylistOnServer('Road', ['t1']);
    offline = false;
    Future<bool>? lateAdd;
    server.onCreate = (_, __) {
      // The user adds a track through the local id mid-flush.
      lateAdd = playlists.addTrackToPlaylist(id!, 't9');
      return 'srv1';
    };
    await PendingChangeSync.flush(server, db);
    expect(await lateAdd, isTrue);
    expect(server.calls.where((c) => c.startsWith('add:')), ['add:srv1:t9']);
    expect(await pending(), isEmpty);
  });

  test('a change queued during a running flush is sent by that flush',
      () async {
    offline = true;
    await playlists.addTrackToPlaylist('p1', 't1');
    offline = false;
    server.onAdd = (_, __) {
      // Arrives while the flush is busy; its own flush call joins in.
      db
          .addPendingChange('favorite', {'trackId': 't5', 'value': true},
              owner: MusicService.ownerOf(server))
          .then((_) => PendingChangeSync.flush(server, db));
      return true;
    };
    await PendingChangeSync.flush(server, db);
    expect(server.calls, ['add:p1:t1', 'favorite:t5:true']);
    expect(await pending(), isEmpty);
  });

  test('creating a playlist on the server announces a playlist change',
      () async {
    offline = true;
    await playlists.createPlaylistOnServer('Road', ['t1']);
    offline = false;
    final before = PendingChangeSync.playlistsChanged.value;
    await PendingChangeSync.flush(server, db);
    expect(PendingChangeSync.playlistsChanged.value, greaterThan(before));
  });

  test('a failed create is kept for the next try', () async {
    offline = true;
    final id = await playlists.createPlaylistOnServer('Road', ['t1']);
    offline = false;
    server.onCreate = (_, __) => null;
    await PendingChangeSync.flush(server, db);
    expect((await pending()).single[0], 'createPlaylist');
    expect(await db.getLocalPlaylist(id!), isNotNull);
  });

  test('concurrent flushes send each change once', () async {
    offline = true;
    final id = await playlists.createPlaylistOnServer('Road', ['t1']);
    await playlists.addTrackToPlaylist(id!, 't2');
    offline = false;
    await Future.wait([
      PendingChangeSync.flush(server, db),
      PendingChangeSync.flush(server, db),
    ]);
    expect(server.calls, ['create:Road:t1', 'add:srv1:t2']);
  });

  test('offline like sticks and is sent later; sync waits for pending likes',
      () async {
    offline = true;
    expect(await FavoritesStore.setFavorite(server, 't1', true), isTrue);
    expect(FavoritesStore.isFavorite('t1'), isTrue);
    expect(server.calls, isEmpty);
    expect(await pending(), [
      ['favorite', {'trackId': 't1', 'value': true}],
    ]);

    // Back, but the like can't be delivered yet: sync must not wipe it.
    offline = false;
    server.onFavorite = (_, __) => throw StateError('unreachable');
    await FavoritesStore.sync(server);
    expect(FavoritesStore.isFavorite('t1'), isTrue);
    expect(await pending(), hasLength(1));

    // Survives a restart.
    await FavoritesStore.load(server);
    expect(FavoritesStore.isFavorite('t1'), isTrue);

    server.onFavorite = (_, __) => true;
    await FavoritesStore.sync(server);
    expect(server.calls.last, 'favorite:t1:true');
    expect(server.serverLikes, {'t1'});
    expect(FavoritesStore.isFavorite('t1'), isTrue);
    expect(await pending(), isEmpty);
  });

  test('added track is pinned so pruning keeps it', () async {
    await registry.setSets(playlists: {'p1'});
    await registry.storePlaylistTrackIds('p1', 'Road', ['t1']);
    await cacheFile('t1');
    await cacheFile('t5');
    server.serverPlaylists['p1'] = ['t1'];

    offline = true;
    expect(await playlists.addTrackToPlaylist('p1', 't5'), isTrue);
    expect(registry.pinnedTrackIds, contains('t5'));
    expect(registry.playlistTrackIds('p1'), ['t1', 't5']);
    expect(registry.isTrackDownloaded('t5'), isTrue);

    // Server back before the change is flushed: pruning reads the server's
    // (older) list but must keep the file and the locally edited list.
    offline = false;
    ConnectivityMonitor.instance = ConnectivityMonitor(
      probeServer: () async => true,
      checkInternet: () async => true,
      internetChanges: const Stream.empty(),
    );
    addTearDown(() => ConnectivityMonitor.instance = null);
    final container = ProviderContainer(overrides: [
      musicServiceProvider.overrideWithValue(server),
      cacheServiceProvider.overrideWithValue(cache),
    ]);
    addTearDown(container.dispose);
    final notifier = container.read(downloadProvider.notifier);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await notifier.pruneUnpinnedTracks();
    expect(cache.isTrackCachedSync('t5'), isTrue);
    expect(registry.playlistTrackIds('p1'), ['t1', 't5']);
  });

  test('online add from any screen keeps a downloaded playlist list fresh',
      () async {
    await registry.setSets(playlists: {'p1'});
    await registry.storePlaylistTrackIds('p1', 'Road', ['t1']);
    expect(await playlists.addTrackToPlaylist('p1', 't2'), isTrue);
    expect(server.calls, ['add:p1:t2']);
    expect(registry.playlistTrackIds('p1'), ['t1', 't2']);
    expect(await pending(), isEmpty);
    expect(await playlists.removeTrackFromPlaylist('p1', 't1'), isTrue);
    expect(registry.playlistTrackIds('p1'), ['t2']);

    // A failed server add changes nothing locally.
    server.onAdd = (_, __) => false;
    expect(await playlists.addTrackToPlaylist('p1', 't9'), isFalse);
    expect(registry.playlistTrackIds('p1'), ['t2']);
  });

  test('changes queued under one account are only sent to that account',
      () async {
    offline = true;
    final id = await playlists.createPlaylistOnServer('Road', ['t1']);
    expect(await FavoritesStore.setFavorite(server, 't7', true), isTrue);
    offline = false;

    final other = _FakeServer('u2');
    await PendingChangeSync.flush(other, db);
    expect(other.calls, isEmpty);
    expect(await pending(), hasLength(2));
    expect(await db.getLocalPlaylist(id!), isNotNull);

    await PendingChangeSync.flush(server, db);
    expect(server.calls, ['create:Road:t1', 'favorite:t7:true']);
    expect(await pending(), isEmpty);
  });

  test('deleting a playlist made offline drops it and its queued edits',
      () async {
    offline = true;
    final id = await playlists.createPlaylistOnServer('Road', ['t1']);
    await playlists.addTrackToPlaylist(id!, 't2');
    await playlists.addTrackToPlaylist('p1', 't3');

    expect(await playlists.deletePlaylist(id), isTrue);
    expect(await db.getLocalPlaylist(id), isNull);
    expect(registry.downloadedPlaylistIds, isNot(contains(id)));
    expect(registry.playlistTrackIds(id), isEmpty);
    expect(await pending(), [
      ['addTrack', {'playlistId': 'p1', 'trackId': 't3'}],
    ]);
    expect(server.calls, isEmpty);
  });

  test('a change of an unknown kind is dropped, not blocking the rest',
      () async {
    await db.addPendingChange('mystery', {'x': 1},
        owner: MusicService.ownerOf(server));
    offline = true;
    await FavoritesStore.setFavorite(server, 't1', true);
    offline = false;
    await PendingChangeSync.flush(server, db);
    expect(server.calls, ['favorite:t1:true']);
    expect(await pending(), isEmpty);
  });
}
