import '../models/jellyfin_models.dart';
import '../models/podcast_episode.dart';
import 'offline_library.dart';

/// Pure local search used while the server is unreachable. No Flutter or
/// Riverpod dependencies.

class OfflineSearchResult {
  final List<JellyfinTrack> tracks;
  final List<JellyfinAlbum> albums;
  final List<JellyfinArtist> artists;
  final List<JellyfinPlaylist> playlists;
  final List<PodcastEpisode> episodes;
  final List<String> genres;

  const OfflineSearchResult({
    this.tracks = const [],
    this.albums = const [],
    this.artists = const [],
    this.playlists = const [],
    this.episodes = const [],
    this.genres = const [],
  });

  bool get isEmpty =>
      genres.isEmpty &&
      tracks.isEmpty &&
      albums.isEmpty &&
      artists.isEmpty &&
      playlists.isEmpty &&
      episodes.isEmpty;
}

/// Inputs for [searchOffline] as the screens build them.
class OfflineSearchInputs {
  final List<JellyfinTrack> tracks;
  final List<JellyfinPlaylist> playlists;
  final List<PodcastEpisode> episodes;

  const OfflineSearchInputs({
    required this.tracks,
    required this.playlists,
    required this.episodes,
  });
}

/// The single place that decides what is searchable offline: downloaded
/// tracks, offline-playable playlists, and episodes. Feed episodes already
/// loaded are only included when the internet is up (they stream); downloaded
/// episodes always are. An episode in both lists appears once.
OfflineSearchInputs buildOfflineSearchInputs({
  required List<JellyfinTrack> downloadedTracks,
  required List<JellyfinPlaylist> offlinePlaylists,
  required List<PodcastEpisode> loadedFeedEpisodes,
  required bool internetAvailable,
  List<PodcastEpisode> downloadedEpisodes = const [],
}) {
  final seen = <String>{};
  return OfflineSearchInputs(
    tracks: downloadedTracks,
    playlists: offlinePlaylists,
    episodes: [
      ...downloadedEpisodes,
      if (internetAvailable) ...loadedFeedEpisodes,
    ].where((e) => seen.add(e.guid)).toList(),
  );
}

OfflineSearchResult searchOffline(
  String query, {
  required List<JellyfinTrack> tracks,
  required List<JellyfinPlaylist> playlists,
  required List<PodcastEpisode> episodes,
}) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return const OfflineSearchResult();
  bool m(String s) => s.toLowerCase().contains(q);

  final matchedTracks = tracks
      .where((t) => m(t.name) || t.artists.any(m) || m(t.albumName))
      .toList();
  final genres = <String>{
    for (final t in tracks)
      for (final g in t.genres)
        if (g.trim().isNotEmpty && m(g.trim())) g.trim(),
  }.toList()
    ..sort();
  return OfflineSearchResult(
    genres: genres,
    tracks: matchedTracks,
    albums: albumsFromTracks(tracks)
        .where((a) => m(a.name) || m(a.artist))
        .toList(),
    artists: artistsFromTracks(tracks).where((a) => m(a.name)).toList(),
    playlists: playlists.where((p) => m(p.name)).toList(),
    episodes: episodes.where((e) => m(e.title) || m(e.podcastTitle)).toList(),
  );
}
