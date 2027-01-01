import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riffhouse/database/app_database.dart';
import 'package:riffhouse/models/jellyfin_models.dart';
import 'package:riffhouse/offline/download_registry.dart';
import 'package:riffhouse/offline/offline_library.dart';
import 'package:riffhouse/providers/auth_provider.dart';
import 'package:riffhouse/providers/library_provider.dart';
import 'package:riffhouse/providers/database_provider.dart';
import 'package:riffhouse/providers/offline_provider.dart';
import 'package:riffhouse/screens/liked_songs_screen.dart';
import 'package:riffhouse/screens/playlist_add_tracks_screen.dart';
import 'package:riffhouse/services/favorites_store.dart';
import 'package:riffhouse/services/music_service.dart';
import 'package:riffhouse/services/playlist_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

JellyfinTrack t(String id,
        {String albumId = '',
        String albumName = '',
        String albumArtist = '',
        List<String> artists = const []}) =>
    JellyfinTrack(
      id: id,
      name: id,
      artists: artists,
      albumArtist: albumArtist,
      albumId: albumId,
      albumName: albumName,
      genres: const [],
      durationMs: 1000,
      serverId: '',
    );

LocalPlaylist row(String id, String name, String json) => LocalPlaylist(
    id: 1,
    jellyfinId: id,
    name: name,
    trackIdsJson: json,
    lastSyncedAt: DateTime(2026));

class _OfflineStatus extends OfflineStatusNotifier {
  @override
  OfflineStatus build() => const OfflineStatus(serverReachable: false);
}

class _FakeRegistry extends Fake implements DownloadRegistry {
  final List<JellyfinTrack> tracks;
  final Map<String, List<String>> lists;
  _FakeRegistry(this.tracks, {this.lists = const {}});
  @override
  Future<List<JellyfinTrack>> downloadedTracks() async => tracks;
  @override
  List<String> playlistTrackIds(String playlistId) =>
      lists[playlistId] ?? const [];
  @override
  bool isTrackDownloaded(String id) => tracks.any((t) => t.id == id);
}

class _LikeService extends Fake implements MusicService {
  @override
  ServerType get type => ServerType.jellyfin;
  @override
  String get serverUrl => 'http://s';
  @override
  String get userId => 'u';
  @override
  bool get isSignedIn => true;
  @override
  Future<bool> setFavorite(String trackId, bool favorite) async => true;
}

class _CountingService extends Fake implements MusicService {
  final calls = <String, int>{};
  void _count(String name) => calls[name] = (calls[name] ?? 0) + 1;

  @override
  Future<List<JellyfinAlbum>> getAlbums() async {
    _count('albums');
    return const [JellyfinAlbum(id: 'a', name: 'A', artist: 'X', trackCount: 1)];
  }

  @override
  Future<List<JellyfinArtist>> getArtists() async {
    _count('artists');
    return const [JellyfinArtist(id: 'x', name: 'X')];
  }

  @override
  Future<List<JellyfinPlaylist>> getPlaylists() async {
    _count('playlists');
    return const [JellyfinPlaylist(id: 'p1', name: 'Road', trackCount: 2)];
  }

  @override
  Future<List<JellyfinTrack>> getAlbumTracks(String albumId) async {
    _count('albumTracks');
    return [t('1')];
  }

  @override
  Future<List<JellyfinTrack>> getPlaylistTracks(String playlistId,
      {bool throwOnError = false}) async {
    _count('playlistTracks');
    return [t('1')];
  }
}

/// A database whose playlist read is already out of date: it answers with
/// the row as it was before another writer (pruning) stored a new list.
class _StaleReadDb extends AppDatabase {
  _StaleReadDb() : super.forTesting(NativeDatabase.memory());

  @override
  Future<LocalPlaylist?> getLocalPlaylist(String jellyfinId) async =>
      row(jellyfinId, 'Road', '[]');
}

class _Library extends TracksNotifier {
  @override
  Future<List<JellyfinTrack>> build() async => [t('1'), t('2'), t('3')];
}

final _bump = StateProvider<int>((ref) => 0);

ProviderContainer offlineContainer(_FakeRegistry registry,
    {AppDatabase? db}) {
  final c = ProviderContainer(overrides: [
    offlineStatusProvider.overrideWith(() => _OfflineStatus()),
    downloadRegistryRevisionProvider.overrideWith((ref) => 0),
    podcastDownloadRevisionProvider.overrideWith((ref) => 0),
    musicServiceProvider.overrideWithValue(null),
    downloadRegistryProvider.overrideWithValue(registry),
    if (db != null) databaseProvider.overrideWithValue(db),
  ]);
  addTearDown(c.dispose);
  return c;
}

void main() {
  test('albumsFromTracks groups by album, counts, sorts, skips empty id', () {
    final albums = albumsFromTracks([
      t('1', albumId: 'b', albumName: 'Beta', albumArtist: 'X'),
      t('2', albumId: 'a', albumName: 'Alpha', albumArtist: 'Y'),
      t('3', albumId: 'b', albumName: 'Beta', albumArtist: 'X'),
      t('4'),
    ]);
    expect(albums.map((a) => a.name), ['Alpha', 'Beta']);
    expect(albums.map((a) => a.trackCount), [1, 2]);
    expect(albums.last.artist, 'X');
    expect(albums.last.id, 'b');
  });

  test('artistsFromTracks prefixes ids, dedupes and sorts', () {
    final artists = artistsFromTracks([
      t('1', artists: ['Zed', 'Amy']),
      t('2', artists: ['Amy']),
    ]);
    expect(artists.map((a) => a.name), ['Amy', 'Zed']);
    expect(artists.first.id, 'offline_artist:Amy');
    expect(offlineArtistPrefix, 'offline_artist:');
  });

  test('tracksForArtist strips the prefix and ignores case', () {
    final tracks = [
      t('1', artists: ['Amy']),
      t('2', artists: ['Zed', 'amy']),
      t('3', artists: ['Zed']),
    ];
    expect(tracksForArtist('offline_artist:Amy', tracks).map((x) => x.id),
        ['1', '2']);
    expect(tracksForArtist('ZED', tracks).map((x) => x.id), ['2', '3']);
  });

  test('playlistsFromRegistry includes only playlists with downloads', () {
    final rows = [
      row('p1', 'One', '["a","b","c"]'),
      row('p2', 'Two', '["x"]'),
      row('p3', 'Bad', 'not json'),
    ];
    final result = playlistsFromRegistry(rows, {'a', 'c'}.contains);
    expect(result.map((p) => p.id), ['p1']);
    expect(result.single.trackCount, 2);
    expect(result.single.name, 'One');
  });

  test('offline albumsProvider lists only albums with downloaded tracks',
      () async {
    final c = ProviderContainer(overrides: [
      offlineStatusProvider.overrideWith(() => _OfflineStatus()),
      downloadRegistryRevisionProvider.overrideWith((ref) => 0),
      podcastDownloadRevisionProvider.overrideWith((ref) => 0),
      musicServiceProvider.overrideWithValue(null),
      downloadRegistryProvider.overrideWithValue(_FakeRegistry([
        t('1', albumId: 'a', albumName: 'Alpha'),
        t('2', albumId: 'a', albumName: 'Alpha'),
      ])),
    ]);
    addTearDown(c.dispose);
    final albums = await c.read(albumsProvider.future);
    expect(albums.map((a) => a.id), ['a']);
    expect(albums.single.trackCount, 2);
  });

  final lib = [
    t('1', albumId: 'a', albumName: 'Alpha', artists: ['Amy']),
    t('2', albumId: 'b', albumName: 'Beta', artists: ['Amy', 'Zed']),
    t('3', albumId: 'b', albumName: 'Beta', artists: ['Zed']),
  ];

  test('offline playlistTracksProvider keeps stored order, drops the rest',
      () async {
    final c = offlineContainer(
        _FakeRegistry(lib, lists: {'p': ['3', 'x', '1']}));
    final tracks = await c.read(playlistTracksProvider('p').future);
    expect(tracks.map((x) => x.id), ['3', '1']);
  });

  test('offline artist providers resolve an offline_artist id', () async {
    final c = offlineContainer(_FakeRegistry(lib));
    final tracks =
        await c.read(artistTracksProvider('offline_artist:Zed').future);
    expect(tracks.map((x) => x.id), ['2', '3']);
    final albums =
        await c.read(artistAlbumsProvider('offline_artist:Amy').future);
    expect(albums.map((a) => a.id), ['a', 'b']);
    expect(albums.last.trackCount, 1);
  });

  test('offline albumTracksProvider lists only downloaded tracks', () async {
    final c = offlineContainer(_FakeRegistry([lib[1]]));
    final tracks = await c.read(albumTracksProvider('b').future);
    expect(tracks.map((x) => x.id), ['2']);
  });

  test('offline playlistsProvider hides a playlist with no downloads',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    for (final e in {'p1': '["1"]', 'p2': '["zzz"]'}.entries) {
      await db.upsertLocalPlaylist(LocalPlaylistsCompanion(
        jellyfinId: Value(e.key),
        name: Value(e.key),
        trackIdsJson: Value(e.value),
        lastSyncedAt: Value(DateTime(2026)),
      ));
    }
    final c = offlineContainer(_FakeRegistry(lib), db: db);
    final playlists = await c.read(playlistsProvider.future);
    expect(playlists.map((p) => p.id), ['p1']);
    expect(playlists.single.trackCount, 1);
  });

  testWidgets('offline Liked Songs shows only downloaded liked tracks',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final service = _LikeService();
    await tester.runAsync(() async {
      for (final id in ['1', '2']) {
        await FavoritesStore.setFavorite(service, id, true);
      }
    });
    await tester.pumpWidget(ProviderScope(
      overrides: [
        offlineStatusProvider.overrideWith(() => _OfflineStatus()),
        downloadRegistryRevisionProvider.overrideWith((ref) => 0),
        podcastDownloadRevisionProvider.overrideWith((ref) => 0),
        musicServiceProvider.overrideWithValue(null),
        downloadedTracksProvider.overrideWith((ref) async => [lib[0], lib[2]]),
      ],
      child: const MaterialApp(home: LikedSongsScreen()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('1 song'), findsOneWidget);
  });

  group('online lists ignore download changes', () {
    test('a registry or podcast revision does not refetch from the server',
        () async {
      final service = _CountingService();
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final c = ProviderContainer(overrides: [
        downloadRegistryRevisionProvider.overrideWith((ref) => ref.watch(_bump)),
        podcastDownloadRevisionProvider.overrideWith((ref) => ref.watch(_bump)),
        musicServiceProvider.overrideWithValue(service),
        databaseProvider.overrideWithValue(db),
      ]);
      addTearDown(c.dispose);
      final subs = [
        c.listen(albumsProvider, (_, __) {}),
        c.listen(artistsProvider, (_, __) {}),
        c.listen(playlistsProvider, (_, __) {}),
        c.listen(albumTracksProvider('a'), (_, __) {}),
        c.listen(playlistTracksProvider('p1'), (_, __) {}),
      ];
      addTearDown(() {
        for (final s in subs) {
          s.close();
        }
      });
      await c.read(albumsProvider.future);
      await c.read(artistsProvider.future);
      await c.read(playlistsProvider.future);
      await c.read(albumTracksProvider('a').future);
      await c.read(playlistTracksProvider('p1').future);

      for (var i = 0; i < 3; i++) {
        c.read(_bump.notifier).state++;
        await Future<void>.delayed(Duration.zero);
        await c.read(albumsProvider.future);
        await c.read(artistsProvider.future);
        await c.read(playlistsProvider.future);
        await c.read(albumTracksProvider('a').future);
        await c.read(playlistTracksProvider('p1').future);
      }
      expect(service.calls, {
        'albums': 1,
        'artists': 1,
        'playlists': 1,
        'albumTracks': 1,
        'playlistTracks': 1,
      });
    });

    test('offline lists still follow download changes', () async {
      var downloads = [t('1', albumId: 'a', albumName: 'A')];
      final c = ProviderContainer(overrides: [
        offlineStatusProvider.overrideWith(() => _OfflineStatus()),
        downloadRegistryRevisionProvider.overrideWith((ref) => ref.watch(_bump)),
        podcastDownloadRevisionProvider.overrideWith((ref) => 0),
        musicServiceProvider.overrideWithValue(null),
        downloadedTracksProvider.overrideWith((ref) async {
          ref.watch(downloadRegistryRevisionProvider);
          return downloads;
        }),
      ]);
      addTearDown(c.dispose);
      final sub = c.listen(albumsProvider, (_, __) {});
      addTearDown(sub.close);
      expect((await c.read(albumsProvider.future)).map((a) => a.id), ['a']);
      downloads = [
        ...downloads,
        t('2', albumId: 'b', albumName: 'B'),
      ];
      c.read(_bump.notifier).state++;
      await Future<void>.delayed(Duration.zero);
      expect((await c.read(albumsProvider.future)).map((a) => a.id),
          ['a', 'b']);
    });
  });

  group('online playlist sync keeps stored track lists', () {
    Future<void> storeList(AppDatabase db) => db.upsertLocalPlaylist(
        LocalPlaylistsCompanion(
          jellyfinId: const Value('p1'),
          name: const Value('Road'),
          trackIdsJson: const Value('["t1","t2"]'),
          lastSyncedAt: Value(DateTime(2026)),
        ));

    test('PlaylistService.syncPlaylists', () async {
      final db = _StaleReadDb();
      addTearDown(db.close);
      await storeList(db);
      await PlaylistService(db, _CountingService()).syncPlaylists();
      final rows = await db.getAllLocalPlaylists();
      expect(rows.single.trackIdsJson, '["t1","t2"]');
    });

    test('playlistsProvider build and refresh', () async {
      final db = _StaleReadDb();
      addTearDown(db.close);
      await storeList(db);
      final c = ProviderContainer(overrides: [
        downloadRegistryRevisionProvider.overrideWith((ref) => 0),
        podcastDownloadRevisionProvider.overrideWith((ref) => 0),
        musicServiceProvider.overrideWithValue(_CountingService()),
        databaseProvider.overrideWithValue(db),
      ]);
      addTearDown(c.dispose);
      await c.read(playlistsProvider.future);
      expect((await db.getAllLocalPlaylists()).single.trackIdsJson,
          '["t1","t2"]');
      await c.read(playlistsProvider.notifier).refresh();
      expect((await db.getAllLocalPlaylists()).single.trackIdsJson,
          '["t1","t2"]');
    });

    test('a new server playlist gets an empty list', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await PlaylistService(db, _CountingService()).syncPlaylists();
      final rows = await db.getAllLocalPlaylists();
      expect(rows.single.jellyfinId, 'p1');
      expect(rows.single.trackIdsJson, '[]');
    });
  });

  group('tracks offered for adding to playlists', () {
    test('offline: only downloaded tracks', () async {
      final c = ProviderContainer(overrides: [
        offlineStatusProvider.overrideWith(() => _OfflineStatus()),
        downloadRegistryRevisionProvider.overrideWith((ref) => 0),
        podcastDownloadRevisionProvider.overrideWith((ref) => 0),
        tracksProvider.overrideWith(() => _Library()),
        downloadedTracksProvider.overrideWith((ref) async => [t('2')]),
      ]);
      addTearDown(c.dispose);
      expect((await c.read(addableTracksProvider.future)).map((x) => x.id),
          ['2']);
    });

    test('online: the whole library', () async {
      final c = ProviderContainer(overrides: [
        downloadRegistryRevisionProvider.overrideWith((ref) => 0),
        podcastDownloadRevisionProvider.overrideWith((ref) => 0),
        tracksProvider.overrideWith(() => _Library()),
        downloadedTracksProvider.overrideWith((ref) async => [t('2')]),
      ]);
      addTearDown(c.dispose);
      expect((await c.read(addableTracksProvider.future)).map((x) => x.id),
          ['1', '2', '3']);
    });
  });

  testWidgets('offline add-tracks screen offers downloads, no Smart Add',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        offlineStatusProvider.overrideWith(() => _OfflineStatus()),
        downloadRegistryRevisionProvider.overrideWith((ref) => 0),
        podcastDownloadRevisionProvider.overrideWith((ref) => 0),
        musicServiceProvider.overrideWithValue(null),
        tracksProvider.overrideWith(() => _Library()),
        downloadedTracksProvider.overrideWith((ref) async => [t('2')]),
        playlistTracksProvider('p1').overrideWith((ref) async => const []),
      ],
      child: const MaterialApp(home: PlaylistAddTracksScreen(playlistId: 'p1')),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Search 1 tracks above to add manually'), findsOneWidget);
    expect(find.textContaining('Smart Add'), findsNothing);
  });
}
