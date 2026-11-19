import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/app_database.dart';
import '../models/jellyfin_models.dart';
import '../providers/library_provider.dart' show localTrackToJellyfin;
import '../services/cache_service.dart';

/// Which tracks the user deliberately downloaded. Stream-cached files do not
/// count: only pinned tracks and tracks of downloaded playlists (whose lists
/// are stored locally) that also exist on disk.
class DownloadRegistry {
  static late DownloadRegistry instance;

  static const pinnedKey = 'pinned_track_ids_v1';
  static const playlistsKey = 'downloaded_playlist_ids_v1';
  static const albumsKey = 'downloaded_album_ids_v1';

  final AppDatabase db;
  final CacheService cache;

  /// Bumped on every change.
  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  Set<String> _pinned = {};
  Set<String> _playlists = {};
  Set<String> _albums = {};
  final Map<String, List<String>> _lists = {};
  final Map<String, String> _names = {};

  /// Pinned ids plus every downloaded playlist's ids; rebuilt lazily after
  /// any change ([_changed]) instead of on every lookup.
  Set<String>? _wanted;

  DownloadRegistry(this.db, this.cache);

  Set<String> get pinnedTrackIds => _pinned;
  Set<String> get downloadedPlaylistIds => _playlists;
  Set<String> get downloadedAlbumIds => _albums;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _pinned = (prefs.getStringList(pinnedKey) ?? []).toSet();
    _playlists = (prefs.getStringList(playlistsKey) ?? []).toSet();
    _albums = (prefs.getStringList(albumsKey) ?? []).toSet();
    _lists.clear();
    _names.clear();
    for (final row in await db.getAllLocalPlaylists()) {
      _names[row.jellyfinId] = row.name;
      _lists[row.jellyfinId] = _decode(row.trackIdsJson);
    }
    _changed();
  }

  static List<String> _decode(String json) {
    try {
      return List<String>.from(jsonDecode(json) as List);
    } catch (_) {
      return [];
    }
  }

  Future<void> setSets({
    Set<String>? pinned,
    Set<String>? playlists,
    Set<String>? albums,
  }) async {
    if (pinned != null) _pinned = {...pinned};
    if (playlists != null) _playlists = {...playlists};
    if (albums != null) _albums = {...albums};
    _changed();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(pinnedKey, _pinned.toList());
    await prefs.setStringList(playlistsKey, _playlists.toList());
    await prefs.setStringList(albumsKey, _albums.toList());
  }

  Future<void> pinTracks(Iterable<String> ids) =>
      setSets(pinned: {..._pinned, ...ids});

  List<String> playlistTrackIds(String playlistId) =>
      _lists[playlistId] ?? const [];

  String? playlistName(String playlistId) => _names[playlistId];

  Future<void> storePlaylistTrackIds(
      String playlistId, String name, List<String> ids) async {
    _lists[playlistId] = List.of(ids);
    _names[playlistId] = name;
    _wanted = null;
    await db.upsertLocalPlaylist(LocalPlaylistsCompanion(
      jellyfinId: Value(playlistId),
      name: Value(name),
      trackIdsJson: Value(jsonEncode(ids)),
      lastSyncedAt: Value(DateTime.now()),
    ));
    _changed();
  }

  /// A playlist made offline got its server id: carries its stored list,
  /// name and downloaded mark over. The caller has already moved the
  /// `LocalPlaylists` row ([AppDatabase.renameLocalPlaylist]).
  Future<void> replacePlaylistId(String oldId, String newId) async {
    final list = _lists.remove(oldId);
    final name = _names.remove(oldId);
    if (list != null) _lists[newId] = list;
    if (name != null) _names[newId] = name;
    _wanted = null;
    if (_playlists.contains(oldId)) {
      await setSets(playlists: {..._playlists.where((id) => id != oldId), newId});
    } else {
      _changed();
    }
  }

  /// Drops a playlist's stored list, name and downloaded mark from memory
  /// (the caller deletes its `LocalPlaylists` row).
  Future<void> forgetPlaylist(String playlistId) async {
    _lists.remove(playlistId);
    _names.remove(playlistId);
    _wanted = null;
    await setSets(
        playlists: {..._playlists.where((id) => id != playlistId)});
  }

  void _changed() {
    _wanted = null;
    revision.value++;
  }

  Set<String> get _wantedIds => _wanted ??= {
        ..._pinned,
        for (final id in _playlists) ...playlistTrackIds(id),
      };

  bool isTrackDownloaded(String id) =>
      _wantedIds.contains(id) && cache.isTrackCachedSync(id);

  Set<String> get downloadedTrackIds =>
      _wantedIds.where(cache.isTrackCachedSync).toSet();

  Future<List<JellyfinTrack>> downloadedTracks() async {
    final ids = downloadedTrackIds;
    final rows = await db.getAllLocalTracks();
    return rows
        .where((r) => ids.contains(r.jellyfinId))
        .map(localTrackToJellyfin)
        .toList();
  }
}
