import 'package:flutter_test/flutter_test.dart';
import 'package:riffhouse/models/jellyfin_models.dart';
import 'package:riffhouse/models/podcast_episode.dart';
import 'package:riffhouse/offline/offline_search.dart';

JellyfinTrack t(String name,
        {String artist = '', String albumId = '', String album = ''}) =>
    JellyfinTrack(
      id: name,
      name: name,
      artists: [artist],
      albumArtist: artist,
      albumId: albumId,
      albumName: album,
      genres: const [],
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

void main() {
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
