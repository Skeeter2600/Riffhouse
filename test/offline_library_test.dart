import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riffhouse/database/app_database.dart';
import 'package:riffhouse/models/jellyfin_models.dart';
import 'package:riffhouse/offline/download_registry.dart';
import 'package:riffhouse/offline/offline_library.dart';
import 'package:riffhouse/providers/auth_provider.dart';
import 'package:riffhouse/providers/library_provider.dart';
import 'package:riffhouse/providers/offline_provider.dart';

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
  _FakeRegistry(this.tracks);
  @override
  Future<List<JellyfinTrack>> downloadedTracks() async => tracks;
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
}
