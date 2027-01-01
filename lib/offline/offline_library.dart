import 'dart:convert';

import '../database/app_database.dart' show LocalPlaylist;
import '../models/jellyfin_models.dart';

/// Pure builders that turn the downloaded tracks into the library lists shown
/// while the server is unreachable. No Flutter or Riverpod dependencies.

const offlineArtistPrefix = 'offline_artist:';

/// One album per distinct non-empty `albumId`, counting only the given tracks.
List<JellyfinAlbum> albumsFromTracks(List<JellyfinTrack> tracks) {
  final byId = <String, List<JellyfinTrack>>{};
  for (final t in tracks) {
    if (t.albumId.isEmpty) continue;
    byId.putIfAbsent(t.albumId, () => []).add(t);
  }
  final albums = [
    for (final e in byId.entries)
      JellyfinAlbum(
        id: e.key,
        name: e.value.first.albumName,
        artist: e.value.first.albumArtist,
        imageTag: e.value.first.imageTag,
        trackCount: e.value.length,
      ),
  ];
  albums.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return albums;
}

/// One artist per distinct name found in the tracks' `artists`.
List<JellyfinArtist> artistsFromTracks(List<JellyfinTrack> tracks) {
  final names = <String>{};
  for (final t in tracks) {
    for (final a in t.artists) {
      if (a.isNotEmpty) names.add(a);
    }
  }
  final sorted = names.toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  return [
    for (final n in sorted) JellyfinArtist(id: '$offlineArtistPrefix$n', name: n),
  ];
}

/// Tracks by the artist, given an offline artist id or a plain name.
List<JellyfinTrack> tracksForArtist(
    String artistIdOrName, List<JellyfinTrack> tracks) {
  final name = (artistIdOrName.startsWith(offlineArtistPrefix)
          ? artistIdOrName.substring(offlineArtistPrefix.length)
          : artistIdOrName)
      .toLowerCase();
  return tracks
      .where((t) => t.artists.any((a) => a.toLowerCase() == name))
      .toList();
}

/// Playlists with at least one downloaded track; `trackCount` counts those.
List<JellyfinPlaylist> playlistsFromRegistry(
    List<LocalPlaylist> rows, bool Function(String id) isDownloaded) {
  final result = <JellyfinPlaylist>[];
  for (final row in rows) {
    List<String> ids;
    try {
      ids = List<String>.from(jsonDecode(row.trackIdsJson) as List);
    } catch (_) {
      ids = const [];
    }
    final count = ids.where(isDownloaded).length;
    if (count > 0) {
      result.add(JellyfinPlaylist(
          id: row.jellyfinId, name: row.name, trackCount: count));
    }
  }
  return result;
}
