import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riffhouse/database/app_database.dart';
import 'package:riffhouse/offline/podcast_download_store.dart';
import 'package:riffhouse/services/cache_service.dart';
import 'package:riffhouse/providers/library_provider.dart';
import 'package:riffhouse/providers/offline_provider.dart';
import 'package:riffhouse/providers/podcast_provider.dart';
import 'package:riffhouse/models/jellyfin_models.dart';
import 'package:riffhouse/models/podcast_episode.dart';
import 'package:riffhouse/offline/offline_search.dart';

JellyfinTrack t(String name,
        {String artist = '',
        String albumId = '',
        String album = '',
        List<String> genres = const []}) =>
    JellyfinTrack(
      id: name,
      name: name,
      artists: [artist],
      albumArtist: artist,
      albumId: albumId,
      albumName: album,
      genres: genres,
      durationMs: 1000,
      serverId: '',
    );

PodcastEpisode ep(String title, String show) => PodcastEpisode(
      guid: title,
      title: title,
      description: '',
      streamUrl: 'http://x',
      pubDate: DateTime(2026),
      imageUrl: '',
      duration: const Duration(minutes: 1),
      podcastFeedId: show,
      podcastTitle: show,
      podcastPublisher: '',
    );

class _OfflineStatus extends OfflineStatusNotifier {
  @override
  OfflineStatus build() => const OfflineStatus(serverReachable: false);
}

class _NoPlaylists extends PlaylistsNotifier {
  @override
  Future<List<JellyfinPlaylist>> build() async => const [];
}

class _LibraryTracks extends TracksNotifier {
  final List<JellyfinTrack> all;
  _LibraryTracks(this.all);
  @override
  Future<List<JellyfinTrack>> build() async => all;
}

void main() {
  setUp(() {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    PodcastDownloadStore.instance =
        PodcastDownloadStore(db, CacheService(db));
  });

  final tracks = [
    t('Hello', artist: 'Adele', albumId: 'a1', album: '25'),
    t('Other', artist: 'Bob', albumId: 'a2', album: 'Blue Album'),
  ];
  OfflineSearchResult s(String q,
          {List<PodcastEpisode> episodes = const []}) =>
      searchOffline(q, tracks: tracks, playlists: [
        const JellyfinPlaylist(id: 'p', name: 'Road Trip', trackCount: 1)
      ], episodes: episodes);

  test('matches by track name, artist, album, case-insensitively', () {
    expect(s('hello').tracks.map((e) => e.name), ['Hello']);
    expect(s('ADELE').tracks.map((e) => e.name), ['Hello']);
    expect(s('adele').artists.map((e) => e.name), ['Adele']);
    expect(s('blue').tracks.map((e) => e.name), ['Other']);
    expect(s('blue').albums.map((e) => e.name), ['Blue Album']);
    expect(s('road').playlists.map((e) => e.name), ['Road Trip']);
  });

  test('episodes match by show title', () {
    final r = s('daily', episodes: [ep('Monday', 'The Daily'), ep('x', 'Y')]);
    expect(r.episodes.map((e) => e.title), ['Monday']);
  });

  test('albums, artists and genres derive only from the supplied tracks', () {
    final supplied = [
      t('A', artist: 'Ann', albumId: 'x', album: 'Rock One', genres: ['Rock']),
    ];
    // A second library track (Rockabilly genre, Rocky artist, Rock Two album)
    // is deliberately not supplied.
    final r = searchOffline('rock',
        tracks: supplied, playlists: const [], episodes: const []);
    expect(r.albums.map((a) => a.name), ['Rock One']);
    expect(r.artists, isEmpty);
    expect(r.genres, ['Rock']);
    expect(
        searchOffline('rocky',
                tracks: supplied, playlists: const [], episodes: const [])
            .isEmpty,
        isTrue);
  });

  test('offlineSearchProvider never surfaces a non-downloaded track',
      () async {
    final downloaded =
        t('Got', artist: 'Ann', albumId: 'd', album: 'Dl', genres: ['Pop']);
    final cachedOnly = t('Cached',
        artist: 'Ann', albumId: 'c', album: 'Cached Album', genres: ['Metal']);
    final c = ProviderContainer(overrides: [
      offlineStatusProvider.overrideWith(() => _OfflineStatus()),
      downloadedTracksProvider.overrideWith((ref) async => [downloaded]),
      tracksProvider
          .overrideWith(() => _LibraryTracks([downloaded, cachedOnly])),
      playlistsProvider.overrideWith(() => _NoPlaylists()),
      recentEpisodesProvider.overrideWith((ref) async => const []),
    ]);
    addTearDown(c.dispose);
    final r = await c.read(offlineSearchProvider('c').future);
    expect(r.tracks.map((e) => e.name), isNot(contains('Cached')));
    expect(r.albums.map((e) => e.name), isNot(contains('Cached Album')));
    final metal = await c.read(offlineSearchProvider('metal').future);
    expect(metal.genres, isEmpty);
    final got = await c.read(offlineSearchProvider('got').future);
    expect(got.tracks.map((e) => e.name), ['Got']);
  });

  test('blank query is empty', () {
    expect(s('  ').isEmpty, isTrue);
    expect(s('').isEmpty, isTrue);
  });

  test('input builder passes only downloaded tracks and gates feed episodes',
      () {
    final down = [tracks.first];
    final feed = [ep('Monday', 'The Daily')];
    final online = buildOfflineSearchInputs(
        downloadedTracks: down,
        offlinePlaylists: const [],
        loadedFeedEpisodes: feed,
        internetAvailable: true);
    expect(online.tracks, down);
    expect(online.episodes, feed);
    final off = buildOfflineSearchInputs(
        downloadedTracks: down,
        offlinePlaylists: const [],
        loadedFeedEpisodes: feed,
        internetAvailable: false);
    expect(off.episodes, isEmpty);
    final r = searchOffline('other',
        tracks: off.tracks, playlists: off.playlists, episodes: off.episodes);
    expect(r.tracks, isEmpty);
  });
}
