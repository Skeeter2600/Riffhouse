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
import 'package:riffhouse/services/favorites_store.dart';
import 'package:riffhouse/services/music_service.dart';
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
}
