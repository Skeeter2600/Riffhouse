import 'package:audio_service/audio_service.dart';

import '../models/jellyfin_models.dart';
import '../offline/offline_library.dart';
import '../offline/playability.dart';
import '../providers/library_provider.dart';
import '../services/music_service.dart';
import '../services/favorites_store.dart';

// ---------------------------------------------------------------------------
// Root media IDs (public so the audio handler can reference them)
// ---------------------------------------------------------------------------

const String kRootHome = 'root_home';
const String kRootPlaylists = 'root_playlists';
const String kRootAlbums = 'root_albums';
const String kRootArtists = 'root_artists';
const String kRootSmartMixes = 'root_smart_mixes';

const String kPrefixPlaylist = 'playlist_';

/// The Liked Songs playlist, which is built on the device from the likes.
const String kLikedSongsContainer =
    '$kPrefixPlaylist${FavoritesStore.likedSongsId}';
const String kPrefixAlbum = 'album_';
const String kPrefixArtist = 'artist_';

const String kSmartMixDaily = 'smart_mix_daily';
const String kSmartMixDailyDrive = 'smart_mix_daily_drive';
const String kSmartMixHeavy = 'smart_mix_heavy_rotation';
const String kSmartMixUndiscovered = 'smart_mix_undiscovered';

/// Smart mix media id → display title and the mix type key used by the app's
/// smart mix cache, so Android Auto and the app show the same mix.
const Map<String, ({String title, String mixType})> kSmartMixes = {
  kSmartMixDaily: (title: 'Daily Mix', mixType: 'daily'),
  kSmartMixDailyDrive: (title: 'Daily Drive', mixType: 'daily_drive'),
  kSmartMixHeavy: (title: 'Heavy Rotation', mixType: 'heavy'),
  kSmartMixUndiscovered: (title: 'Undiscovered', mixType: 'undiscovered'),
};

/// Most tracks listed for one container. A browse result travels in a single
/// Binder transaction (~1MB); very long playlists would overflow it and show
/// nothing. Playback still uses the full track list.
const int kMaxBrowseTracks = 200;

/// Package name used to build android.resource:// URIs for bundled drawables.
const String _kPackage = 'com.riffhouse.mobile_music_player';

// ---------------------------------------------------------------------------
// Android Auto content-style constants
// https://developer.android.com/training/cars/media#apply-content-style
// ---------------------------------------------------------------------------

/// Set this to true on the root MediaItem extras to opt into content styling.
const String kContentStyleSupported =
    'android.media.browse.CONTENT_STYLE_SUPPORTED';

/// Hint applied to browsable (container) children of a node.
const String kContentStyleBrowsableHint =
    'android.media.browse.CONTENT_STYLE_BROWSABLE_HINT';

/// Hint applied to playable (leaf) children of a node.
const String kContentStylePlayableHint =
    'android.media.browse.CONTENT_STYLE_PLAYABLE_HINT';

/// Display as a grid of cards with large artwork.
const int kContentStyleGrid = 2;

/// Display as a list with smaller artwork on the left.
const int kContentStyleList = 1;

// Extras map reused by all browsable container nodes (shows children as grid)
const Map<String, dynamic> _kGridExtras = {
  kContentStyleSupported: true,
  kContentStyleBrowsableHint: kContentStyleGrid,
  kContentStylePlayableHint: kContentStyleList,
};

/// Extra used by Android Auto to display a MediaItem as a non-clickable section header.
const String kAndroidMediaBrowseHeader = 'android.media.browse.extra.HEADER';

// ---------------------------------------------------------------------------
// AndroidAutoHandler
// ---------------------------------------------------------------------------

/// Manages the MediaBrowser content tree exposed to Android Auto / Automotive OS.
///
/// Call [updateLibrary] whenever the Jellyfin library changes. Android Auto
/// will re-query [getChildren] to refresh its browse view.

class AndroidAutoHandler {
  List<JellyfinPlaylist> _playlists = [];
  List<JellyfinAlbum> _albums = [];
  List<JellyfinArtist> _artists = [];
  List<RecentlyPlayedItem> _recentlyPlayed = [];
  List<JellyfinAlbum> _newAlbums = [];

  /// Jellyfin server base URL and token — needed to build artwork URIs
  /// that Android Auto can fetch without a browser auth session.
  MusicService service;

  /// Map of container id → track list.
  ///
  /// Keys follow the pattern `playlist_<id>` or `album_<id>`.
  ///
  /// Always a growable map owned by this class: tracks are loaded lazily per
  /// container, so it must never be swapped for a caller's (possibly const) map.
  final Map<String, List<JellyfinTrack>> _tracksByContainer = {};

  /// Callback to get cached artwork local file path
  final String? Function(String remoteUrl) getCachedArtPath;

  /// Callback to request background download of artwork for a remote URL
  final void Function(String remoteUrl, String parentId) requestArtDownload;

  /// Callback to translate local file path to a content:// URI
  final String Function(String localPath) toContentUri;

  AndroidAutoHandler({
    required this.service,
    required this.getCachedArtPath,
    required this.requestArtDownload,
    required this.toContentUri,
  });

  // ── Offline ────────────────────────────────────────────────────────────────
  // While the server is unreachable the tree is built from this snapshot of
  // the deliberately downloaded tracks (the registry reads are async, browse
  // is sync) so every list shows only what will play.

  List<JellyfinTrack> _downloaded = [];
  List<JellyfinPlaylist> _offlinePlaylists = [];
  Map<String, List<String>> _offlinePlaylistTrackIds = {};

  bool get _offline => Playability.instance.offline;
  bool _canPlay(JellyfinTrack t) => Playability.instance.canPlay(t);

  /// Replaces the downloaded-content snapshot. [playlists] are the stored
  /// playlists with at least one downloaded track, [playlistTrackIds] their
  /// stored track-id lists.
  void updateOfflineSnapshot({
    required List<JellyfinTrack> tracks,
    required List<JellyfinPlaylist> playlists,
    required Map<String, List<String>> playlistTrackIds,
  }) {
    _downloaded = tracks;
    _offlinePlaylists = playlists;
    _offlinePlaylistTrackIds = playlistTrackIds;
  }

  /// Tracks of [containerId] that can play right now.
  List<JellyfinTrack> _playableTracks(String containerId) {
    var tracks = _tracksByContainer[containerId] ?? const <JellyfinTrack>[];
    if (_offline) {
      // Prefer what is stored on the device over a (possibly stale) server list.
      if (containerId.startsWith(kPrefixAlbum)) {
        final id = containerId.substring(kPrefixAlbum.length);
        tracks = _downloaded.where((t) => t.albumId == id).toList();
      } else if (containerId.startsWith(kPrefixPlaylist) &&
          _offlinePlaylistTrackIds
              .containsKey(containerId.substring(kPrefixPlaylist.length))) {
        final ids = _offlinePlaylistTrackIds[
            containerId.substring(kPrefixPlaylist.length)]!;
        final byId = {for (final t in _downloaded) t.id: t};
        tracks = [
          for (final id in ids)
            if (byId[id] != null) byId[id]!,
        ];
      } else if (containerId.startsWith(kPrefixArtist)) {
        tracks = tracksForArtist(
            containerId.substring(kPrefixArtist.length), _downloaded);
      }
    }
    return tracks.where(_canPlay).toList();
  }

  /// Drops the cached smart mixes: what they hold depends on connectivity.
  void clearSmartMixes() =>
      _tracksByContainer.removeWhere((k, _) => k.startsWith('smart_mix_'));

  /// Downloaded tracks by an offline artist id (or name), for "Play All".
  List<JellyfinTrack> offlineArtistTracks(String artistIdOrName) =>
      tracksForArtist(artistIdOrName, _downloaded).where(_canPlay).toList();

  List<JellyfinAlbum> get _visibleAlbums =>
      _offline ? albumsFromTracks(_downloaded) : _albums;
  List<JellyfinArtist> get _visibleArtists =>
      _offline ? artistsFromTracks(_downloaded) : _artists;
  List<JellyfinPlaylist> get _visiblePlaylists =>
      _offline ? _offlinePlaylists : _playlists;

  /// Resolves the most reliable art URI for a browse item, caching in background if needed.
  Uri? _resolveArtUri(String itemId, String? imageTag, String parentId) {
    if (!service.isSignedIn) return null;
    final remoteUrl = _artUrl(itemId, imageTag: imageTag);
    final cachedPath = getCachedArtPath(remoteUrl);
    if (cachedPath != null) {
      final contentUriStr = toContentUri(cachedPath);
      return Uri.parse(contentUriStr);
    } else {
      // Trigger background download and return the remote URL as fallback
      requestArtDownload(remoteUrl, parentId);
      return Uri.parse(remoteUrl);
    }
  }
  void updateService(MusicService newService) {
    service = newService;
  }

  bool hasContainer(String containerId) {
    return _tracksByContainer.containsKey(containerId) &&
        _tracksByContainer[containerId]!.isNotEmpty;
  }

  void updateContainer(String containerId, List<JellyfinTrack> tracks) {
    _tracksByContainer[containerId] = tracks;
  }

  // ---------------------------------------------------------------------------
  // Library update
  // ---------------------------------------------------------------------------

  /// Replace the cached library data. Should be called after every sync with
  /// the Jellyfin server.
  void updateLibrary(
    List<JellyfinPlaylist> playlists,
    List<JellyfinAlbum> albums,
    List<JellyfinArtist> artists,
    Map<String, List<JellyfinTrack>> tracksByContainer, {
    List<JellyfinTrack> recentTracks = const [],
    List<RecentlyPlayedItem> recentlyPlayed = const [],
    List<JellyfinAlbum> newAlbums = const [],
  }) {
    _playlists = playlists;
    _albums = albums;
    _artists = artists;
    // Merge rather than replace, so containers already loaded on demand
    // survive a library sync.
    _tracksByContainer.addAll(tracksByContainer);
    _recentlyPlayed = recentlyPlayed;
    _newAlbums = newAlbums;
  }

  // ---------------------------------------------------------------------------
  // URL helpers
  // ---------------------------------------------------------------------------

  /// Builds an image URL for [itemId] that needs no auth headers, so
  /// background fetchers (Android Auto, notification shade) can load it.
  String _artUrl(String itemId, {String? imageTag}) =>
      service.artworkUrl(itemId, imageTag: imageTag);

  // ---------------------------------------------------------------------------
  // MediaBrowser tree
  // ---------------------------------------------------------------------------

  /// Returns the list of [MediaItem]s that are children of [parentMediaId].
  ///
  /// This method is called by Android Auto when the user navigates the browse
  /// tree. [options] contains pagination hints (ignored here for simplicity).
  List<MediaItem> getChildren(
    String parentMediaId,
    Map<String, dynamic>? options,
  ) {
    // ── Root ──────────────────────────────────────────────────────────────────
    if (parentMediaId == AudioService.browsableRootId) {
      return _buildRoot();
    }

    // ── Home ──────────────────────────────────────────────────────────────────
    if (parentMediaId == kRootHome) {
      return _buildHome();
    }

    // ── Playlists ─────────────────────────────────────────────────────────────
    if (parentMediaId == kRootPlaylists) {
      return _buildPlaylistBrowse();
    }

    if (parentMediaId.startsWith(kPrefixPlaylist)) {
      return _buildTrackList(parentMediaId);
    }

    // ── Albums ────────────────────────────────────────────────────────────────
    if (parentMediaId == kRootAlbums) {
      return _buildAlbumBrowse();
    }

    if (parentMediaId.startsWith(kPrefixAlbum)) {
      return _buildTrackList(parentMediaId);
    }

    // ── Artists ───────────────────────────────────────────────────────────────
    if (parentMediaId == kRootArtists) {
      return _buildArtistBrowse();
    }

    if (parentMediaId.startsWith(kPrefixArtist)) {
      return _buildArtistAlbums(parentMediaId);
    }

    if (parentMediaId == kRootSmartMixes) {
      return _buildSmartMixes();
    }

    if (parentMediaId.startsWith('smart_mix_')) {
      return _buildTrackList(parentMediaId);
    }

    return const [];
  }

  List<MediaItem> _buildRoot() {
    return [
      MediaItem(
        id: kRootHome,
        title: 'Library',
        playable: false,
        artUri: Uri.parse('android.resource://$_kPackage/drawable/ic_home'),
        extras: _kGridExtras,
      ),
      MediaItem(
        id: kRootPlaylists,
        title: 'Playlists',
        playable: false,
        artUri: Uri.parse('android.resource://$_kPackage/drawable/ic_playlist'),
        extras: _kGridExtras,
      ),
      MediaItem(
        id: kRootAlbums,
        title: 'Albums',
        playable: false,
        artUri: Uri.parse('android.resource://$_kPackage/drawable/ic_album'),
        extras: _kGridExtras,
      ),
    ];
  }

  // ---------------------------------------------------------------------------
  // Home — smart mixes first, then recent albums + playlists as a grid
  // ---------------------------------------------------------------------------

  List<MediaItem> _buildHome() {
    final items = <MediaItem>[];

    // ── Smart Mixes (pinned items directly at the top) ────────────────────────
    items.addAll(_buildSmartMixes());

    // ── Recently Played (from local selection history) ───────────────────────
    // Only albums, playlists and artists have a browse node here; mixes and
    // single tracks would open as an empty folder.
    final offlineAlbumIds = {for (final a in _visibleAlbums) a.id};
    final offlinePlaylistIds = {for (final p in _visiblePlaylists) p.id};
    final offlineArtistNames = {
      for (final a in _visibleArtists) a.name.toLowerCase()
    };
    bool hasContent(RecentlyPlayedItem item) {
      if (!_offline) return true;
      switch (item.type) {
        case RecentlyPlayedType.album:
          return offlineAlbumIds.contains(item.id);
        case RecentlyPlayedType.playlist:
          return offlinePlaylistIds.contains(item.id);
        default:
          return offlineArtistNames.contains(item.title.toLowerCase());
      }
    }

    final browsableRecents = _recentlyPlayed.where((item) =>
        (item.type == RecentlyPlayedType.album ||
            item.type == RecentlyPlayedType.playlist ||
            item.type == RecentlyPlayedType.artist) &&
        hasContent(item));
    for (final item in browsableRecents.take(8)) {
      final containerId = item.type == RecentlyPlayedType.album
          ? '$kPrefixAlbum${item.id}'
          : item.type == RecentlyPlayedType.playlist
              ? '$kPrefixPlaylist${item.id}'
              : item.type == RecentlyPlayedType.artist
                  ? '$kPrefixArtist${_offline ? '$offlineArtistPrefix${item.title}' : item.id}'
                  : item.id;
      
      items.add(MediaItem(
        id: containerId,
        title: item.title,
        displaySubtitle: item.subtitle,
        artUri: _resolveArtUri(item.id, item.imageTag, kRootHome),
        playable: item.type == RecentlyPlayedType.track,
        extras: _kGridExtras,
      ));
    }

    // ── Newly Added (New For You) ───────────────────────────────────────────
    // New albums are server content: hidden while offline.
    for (final album
        in _offline ? const <JellyfinAlbum>[] : _newAlbums.take(6)) {
      items.add(MediaItem(
        id: '$kPrefixAlbum${album.id}',
        title: album.name,
        artist: album.artist,
        artUri: _resolveArtUri(album.id, album.imageTag, kRootHome),
        playable: false,
        extras: _kGridExtras,
      ));
    }

    // ── Playlists ───────────────────────────────────────────────────────────
    for (final playlist in _visiblePlaylists.take(4)) {
      items.add(MediaItem(
        id: '$kPrefixPlaylist${playlist.id}',
        title: playlist.name,
        displaySubtitle: '${playlist.trackCount} tracks',
        artUri: _resolveArtUri(playlist.id, playlist.imageTag, kRootHome),
        playable: false,
        extras: _kGridExtras,
      ));
    }

    return items;
  }

  // ---------------------------------------------------------------------------
  // Playlists
  // ---------------------------------------------------------------------------

  List<MediaItem> _buildPlaylistBrowse() {
    final liked = _offline
        ? _downloaded.where((t) => FavoritesStore.isFavorite(t.id)).length
        : FavoritesStore.count;
    return [
      // Liked Songs comes first, once there is something in it.
      if (liked > 0)
        MediaItem(
          id: kLikedSongsContainer,
          title: FavoritesStore.likedSongsTitle,
          displaySubtitle: '$liked ${liked == 1 ? 'track' : 'tracks'}',
          artUri: Uri.parse(
              'android.resource://$_kPackage/drawable/ic_favorite_on'),
          playable: false,
          extras: _kGridExtras,
        ),
      // Cap at 100 — Android Binder IPC buffer limit is ~1MB per transaction.
      ..._visiblePlaylists.take(100).map((playlist) {
        return MediaItem(
          id: '$kPrefixPlaylist${playlist.id}',
          title: playlist.name,
          displaySubtitle: '${playlist.trackCount} tracks',
          artUri:
              _resolveArtUri(playlist.id, playlist.imageTag, kRootPlaylists),
          playable: false,
          extras: _kGridExtras,
        );
      }),
    ];
  }

  // ---------------------------------------------------------------------------
  // Albums
  // ---------------------------------------------------------------------------

  List<MediaItem> _buildAlbumBrowse() {
    // Cap at 100 — Android Binder IPC buffer limit is ~1MB per transaction.
    // Each MediaItem with a full art URL can be 8-12KB; 200+ blows the buffer.
    return _visibleAlbums.take(100).map((album) {
      return MediaItem(
        id: '$kPrefixAlbum${album.id}',
        title: album.name,
        artist: album.artist,
        artUri: _resolveArtUri(album.id, album.imageTag, kRootAlbums),
        playable: false,
        extras: _kGridExtras,
      );
    }).toList();
  }

  // ---------------------------------------------------------------------------
  // Artists
  // ---------------------------------------------------------------------------

  List<MediaItem> _buildArtistBrowse() {
    return _visibleArtists.map((artist) {
      return MediaItem(
        id: '$kPrefixArtist${artist.id}',
        title: artist.name,
        artUri: artist.imageTag != null
            ? _resolveArtUri(artist.id, artist.imageTag, kRootArtists)
            : null,
        playable: false,
        extras: _kGridExtras,
      );
    }).toList();
  }

  /// Returns the albums that belong to a given artist, making them browsable
  /// so the user can drill further into individual tracks.
  List<MediaItem> _buildArtistAlbums(String artistMediaId) {
    final artistId = artistMediaId.substring(kPrefixArtist.length);
    
    // Find the artist object to get the actual name
    final artistObj = _visibleArtists.firstWhere(
      (a) => a.id == artistId,
      orElse: () => JellyfinArtist(id: artistId, name: ''),
    );
    final artistName = artistObj.name;
    if (artistName.isEmpty) return const [];

    final artistAlbums = _offline
        ? albumsFromTracks(tracksForArtist(artistName, _downloaded))
        : _albums
            .where((a) => a.artist.toLowerCase() == artistName.toLowerCase())
            .toList();

    final items = <MediaItem>[];

    // Add "Play All Songs" playable shortcut at the top
    items.add(MediaItem(
      id: 'artist_play_all_$artistId',
      title: 'Play All Songs',
      displaySubtitle: artistName,
      playable: true,
      artUri: artistObj.imageTag != null
          ? _resolveArtUri(artistObj.id, artistObj.imageTag, artistMediaId)
          : null,
      extras: const {
        kContentStyleSupported: true,
        kContentStylePlayableHint: kContentStyleList,
      },
    ));

    items.addAll(artistAlbums.map((album) {
      return MediaItem(
        id: '$kPrefixAlbum${album.id}',
        title: album.name,
        artist: album.artist,
        artUri: _resolveArtUri(album.id, album.imageTag, artistMediaId),
        playable: false,
        extras: _kGridExtras,
      );
    }));

    return items;
  }

  // ---------------------------------------------------------------------------
  // Smart Mixes
  // ---------------------------------------------------------------------------
  /// Titles, subtitles and artwork mirror the mix cards on the app's home
  /// screen (same icon and gradient per mix).
  List<MediaItem> _buildSmartMixes() {
    MediaItem mix(String id, String title, String subtitle, String drawable) {
      return MediaItem(
        id: id,
        title: title,
        displaySubtitle: subtitle,
        artUri: Uri.parse('android.resource://$_kPackage/drawable/$drawable'),
        playable: false,
        extras: _kGridExtras,
      );
    }

    // Offline, a mix is listed only once it has resolved with at least one
    // playable track (the audio handler resolves them eagerly).
    bool listed(String id) {
      if (!_offline) return true;
      final loaded = _tracksByContainer[id];
      return loaded != null && loaded.any(_canPlay);
    }

    return [
      if (listed(kSmartMixDaily))
        mix(kSmartMixDaily, 'Daily Mix', 'Curated for you', 'mix_daily'),
      if (listed(kSmartMixDailyDrive))
        mix(kSmartMixDailyDrive, 'Daily Drive', 'News + music',
            'mix_daily_drive'),
      if (listed(kSmartMixHeavy))
        mix(kSmartMixHeavy, 'Heavy Rotation', 'Your favorites', 'mix_heavy'),
      if (listed(kSmartMixUndiscovered))
        mix(kSmartMixUndiscovered, 'Undiscovered', 'New to you',
            'mix_undiscovered'),
    ];
  }

  // ---------------------------------------------------------------------------
  // Track lists (shared by playlists and albums)
  // ---------------------------------------------------------------------------

  List<MediaItem> _buildTrackList(String containerId) {
    final tracks = _playableTracks(containerId);
    return tracks.take(kMaxBrowseTracks).map((track) {
      // Prefer track-level imageTag for most precise artwork;
      // fall back to album-level art if track has no own image.
      final artUri = track.id.startsWith('podcast_')
          ? (track.imageTag != null ? Uri.tryParse(track.imageTag!) : null)
          : track.imageTag != null && track.imageTag!.isNotEmpty
          ? _resolveArtUri(track.id, track.imageTag, containerId)
          : (track.albumId.isNotEmpty
              ? _resolveArtUri(track.albumId, null, containerId)
              : _resolveArtUri(track.id, null, containerId));
      return MediaItem(
        id: track.id,
        title: track.title,
        album: track.album,
        artist: track.artist,
        duration: track.duration,
        artUri: artUri,
        playable: true,
        extras: {
          kContentStyleSupported: true,
          kContentStylePlayableHint: kContentStyleList,
          'containerId': containerId,
        },
      );
    }).toList();
  }

  // ---------------------------------------------------------------------------
  // Search (voice + text)
  // ---------------------------------------------------------------------------

  /// Returns search results as a flat list of playable [MediaItem]s.
  /// Tracks come first, then albums (shown as browsable containers).
  List<MediaItem> searchLocal(String query) {
    final q = query.toLowerCase();
    final results = <MediaItem>[];

    // Matching tracks from all loaded containers (offline: plus everything
    // downloaded); only tracks that can play right now.
    final seen = <String>{};
    final searchable = [
      for (final tracks in _tracksByContainer.values) ...tracks,
      if (_offline) ..._downloaded,
    ];
    {
      for (final track in searchable) {
        if (!_canPlay(track) || !seen.add(track.id)) continue;
        if (track.title.toLowerCase().contains(q) ||
            track.artist.toLowerCase().contains(q) ||
            track.album.toLowerCase().contains(q)) {
          final artUri = track.imageTag != null && track.imageTag!.isNotEmpty
              ? _resolveArtUri(track.id, track.imageTag, 'search')
              : (track.albumId.isNotEmpty
                  ? _resolveArtUri(track.albumId, null, 'search')
                  : null);
          results.add(MediaItem(
            id: track.id,
            title: track.title,
            album: track.album,
            artist: track.artist,
            duration: track.duration,
            artUri: artUri,
            playable: true,
            extras: const {
              kContentStyleSupported: true,
              kContentStylePlayableHint: kContentStyleList,
            },
          ));
        }
      }
    }

    // Matching albums (browsable)
    for (final album in _visibleAlbums) {
      if (album.name.toLowerCase().contains(q) ||
          album.artist.toLowerCase().contains(q)) {
        results.add(MediaItem(
          id: '$kPrefixAlbum${album.id}',
          title: album.name,
          artist: album.artist,
          artUri: _resolveArtUri(album.id, album.imageTag, 'search'),
          playable: false,
          extras: _kGridExtras,
        ));
      }
    }

    return results.take(25).toList();
  }

  /// Returns the container ID (playlist/album/smart mix) that contains [trackId].
  String? findContainerForTrack(String trackId) {
    for (final entry in _tracksByContainer.entries) {
      if (entry.value.any((t) => t.id == trackId)) {
        return entry.key;
      }
    }
    return null;
  }

  /// Returns the list of tracks for a container.
  List<JellyfinTrack> getTracksForContainer(String containerId) {
    return _playableTracks(containerId);
  }

  /// Finds a track by its ID across all cached containers.
  JellyfinTrack? findTrackById(String trackId) {
    for (final tracks in _tracksByContainer.values) {
      for (final track in tracks) {
        if (track.id == trackId) {
          return track;
        }
      }
    }
    for (final track in _downloaded) {
      if (track.id == trackId) return track;
    }
    return null;
  }
}
