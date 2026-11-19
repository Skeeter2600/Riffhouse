import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riffhouse/audio/android_auto_handler.dart';
import 'package:riffhouse/models/jellyfin_models.dart';
import 'package:riffhouse/offline/playability.dart';
import 'package:riffhouse/services/jellyfin_service.dart';

JellyfinTrack _t(String id, String albumId, String artist) => JellyfinTrack(
      id: id,
      name: 'Track $id',
      artists: [artist],
      albumArtist: artist,
      albumId: albumId,
      albumName: 'Album $albumId',
      genres: const [],
      durationMs: 1000,
      serverId: 's',
    );

void main() {
  final downloadedIds = {'a1', 'b1'};
  var reachable = false;

  final a1 = _t('a1', 'A', 'Ann');
  final a2 = _t('a2', 'A', 'Ann'); // not downloaded
  final b1 = _t('b1', 'B', 'Bob');
  final c1 = _t('c1', 'C', 'Cy'); // whole album not downloaded

  AndroidAutoHandler build() {
    Playability.instance = Playability(
      serverReachable: () => reachable,
      internetAvailable: () => reachable,
      isTrackDownloaded: downloadedIds.contains,
      isEpisodeDownloaded: (_) => false,
    );
    final h = AndroidAutoHandler(
      service: JellyfinService(serverUrl: 'http://server', accessToken: 't'),
      getCachedArtPath: (_) => null,
      requestArtDownload: (_, __) {},
      toContentUri: (p) => p,
    );
    h.updateLibrary(
      [JellyfinPlaylist(id: 'p1', name: 'P1', trackCount: 3)],
      [
        JellyfinAlbum(id: 'A', name: 'Album A', artist: 'Ann', trackCount: 2),
        JellyfinAlbum(id: 'B', name: 'Album B', artist: 'Bob', trackCount: 1),
        JellyfinAlbum(id: 'C', name: 'Album C', artist: 'Cy', trackCount: 1),
      ],
      [JellyfinArtist(id: 'x', name: 'Ann'), JellyfinArtist(id: 'y', name: 'Cy')],
      {
        'album_A': [a1, a2],
        'album_C': [c1],
        'playlist_p1': [a1, a2, c1],
      },
      newAlbums: [
        JellyfinAlbum(id: 'C', name: 'Album C', artist: 'Cy', trackCount: 1)
      ],
    );
    return h;
  }

  void snapshot(AndroidAutoHandler h) => h.updateOfflineSnapshot(
        tracks: [a1, b1],
        playlists: [JellyfinPlaylist(id: 'p1', name: 'P1', trackCount: 1)],
        playlistTrackIds: {
          'p1': ['a1', 'a2', 'c1']
        },
      );

  setUp(() => reachable = false);

  test('offline browse tree lists only downloaded albums', () {
    final h = build();
    snapshot(h);
    expect(h.getChildren(kRootAlbums, null).map((i) => i.id),
        ['album_A', 'album_B']);
    expect(h.getChildren('album_A', null).map((i) => i.id), ['a1']);
    expect(h.getChildren(kRootArtists, null).map((i) => i.title),
        ['Ann', 'Bob']);
    expect(h.getChildren('${kPrefixPlaylist}p1', null).map((i) => i.id), ['a1']);
    expect(h.getChildren(kRootPlaylists, null).map((i) => i.id),
        ['playlist_p1']);
  });

  test('offline home hides New Albums and empty containers', () {
    final h = build();
    snapshot(h);
    final ids = h.getChildren(kRootHome, null).map((i) => i.id).toList();
    expect(ids, isNot(contains('album_C')));
    expect(ids, contains('playlist_p1'));
  });

  test('offline search finds downloaded tracks only', () {
    final h = build();
    snapshot(h);
    expect(h.searchLocal('track').map((i) => i.id), ['a1', 'b1']);
    expect(h.searchLocal('Album C'), isEmpty);
  });

  test('back online everything is listed again', () {
    final h = build();
    snapshot(h);
    reachable = true;
    expect(h.getChildren(kRootAlbums, null), hasLength(3));
    expect(h.getChildren('album_A', null).map((i) => i.id), ['a1', 'a2']);
    expect(h.getChildren(kRootHome, null).map((i) => i.id), contains('album_C'));
  });

  test('cold start offline: first getChildren(root/home) is already filtered',
      () {
    final h = build(); // offline before anything was snapshotted
    final all = <MediaItem>[
      ...h.getChildren(AudioService.browsableRootId, null),
      ...h.getChildren(kRootHome, null),
      ...h.getChildren(kRootAlbums, null),
      ...h.getChildren('album_A', null),
      ...h.getChildren('${kPrefixPlaylist}p1', null),
    ];
    final playableIds = all.where((i) => i.playable == true).map((i) => i.id);
    expect(playableIds, everyElement(isIn(downloadedIds))); // no a2/c1 leaks
    expect(h.getChildren(kRootAlbums, null), isEmpty);
    expect(h.getChildren(kRootHome, null).map((i) => i.id),
        isNot(contains('album_C')));

    snapshot(h);
    final after = h.getChildren('album_A', null).map((i) => i.id);
    expect(after, ['a1']);
  });

  test('offline: a mix is listed only once it resolved with a playable track',
      () {
    final h = build();
    snapshot(h);
    List<String> mixes() => h
        .getChildren(kRootSmartMixes, null)
        .map((i) => i.id)
        .toList();
    expect(mixes(), isEmpty); // unresolved
    h.updateContainer(kSmartMixDaily, [a1]);
    h.updateContainer(kSmartMixHeavy, const []); // resolved empty
    expect(mixes(), [kSmartMixDaily]);
  });

  test('clearSmartMixes drops cached mixes but keeps other containers', () {
    final h = build();
    snapshot(h);
    h.updateContainer(kSmartMixDaily, [a1]);
    h.clearSmartMixes();
    expect(h.hasContainer(kSmartMixDaily), isFalse);
    expect(h.hasContainer('album_A'), isTrue);
  });
}
