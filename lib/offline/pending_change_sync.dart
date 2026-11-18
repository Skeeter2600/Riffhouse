import 'dart:convert';

import '../database/app_database.dart';
import '../services/music_service.dart';
import '../utils/log.dart';
import 'download_registry.dart';

/// Sends the playlist edits and likes made while the server was unreachable
/// (the `PendingChanges` table), oldest first.
///
/// Each row is deleted as soon as the server accepted it, so a flush that
/// stops halfway never sends a change twice. On the first failure it stops
/// and the rest waits for the next flush. A playlist edit the server turns
/// down while it is reachable (the playlist is gone) is dropped.
class PendingChangeSync {
  PendingChangeSync._();

  static const createPlaylist = 'createPlaylist';
  static const addTrack = 'addTrack';
  static const removeTrack = 'removeTrack';
  static const favorite = 'favorite';

  /// Prefix of the id a playlist created offline has until it is sent.
  static const localPrefix = 'local_';

  static Future<void>? _running;

  /// Local playlist ids already created on the server, to their server ids.
  /// Screens opened before the flush may still use the local id.
  static final Map<String, String> _serverIds = {};

  static String serverIdFor(String playlistId) =>
      _serverIds[playlistId] ?? playlistId;

  /// Sends what is pending. A call while a flush runs waits for that one.
  static Future<void> flush(MusicService service, AppDatabase db) {
    if (!service.isSignedIn) return Future.value();
    return _running ??= _flush(service, db).whenComplete(() => _running = null);
  }

  static Future<void> _flush(MusicService service, AppDatabase db) async {
    try {
      while (true) {
        final rows = await db.getPendingChanges();
        if (rows.isEmpty) return;
        if (!await _send(service, db, rows.first)) return;
      }
    } catch (e) {
      logDebug('[PendingChangeSync] stopped: $e');
    }
  }

  /// Sends one row; returns whether the flush can go on.
  static Future<bool> _send(
      MusicService service, AppDatabase db, PendingChange row) async {
    final p = jsonDecode(row.payloadJson) as Map<String, dynamic>;
    switch (row.kind) {
      case createPlaylist:
        final localId = p['localId'] as String;
        final newId = await service.createPlaylist(
            p['name'] as String, List<String>.from(p['trackIds'] as List));
        if (newId == null) return false;
        await _rekey(db, row.id, localId, newId);
        return true;
      case addTrack:
      case removeTrack:
        final playlistId = serverIdFor(p['playlistId'] as String);
        final trackId = p['trackId'] as String;
        final ok = row.kind == addTrack
            ? await service.addTrackToPlaylist(playlistId, trackId)
            : await service.removeTrackFromPlaylist(playlistId, trackId);
        return _finish(service, db, row, ok);
      case favorite:
        final ok = await service.setFavorite(
            p['trackId'] as String, p['value'] as bool);
        return _finish(service, db, row, ok);
      default:
        logDebug('[PendingChangeSync] unknown change ${row.kind}');
        return false;
    }
  }

  /// Deletes [row] once sent. A refusal only drops it when the server is
  /// reachable, i.e. it really turned this change down.
  static Future<bool> _finish(MusicService service, AppDatabase db,
      PendingChange row, bool ok) async {
    if (!ok) {
      bool reachable;
      try {
        reachable = await service.isReachable();
      } catch (_) {
        reachable = false;
      }
      if (!reachable) return false;
      logDebug('[PendingChangeSync] server refused ${row.kind} '
          '${row.payloadJson}; dropped');
    }
    await db.deletePendingChange(row.id);
    return true;
  }

  /// The playlist now exists on the server as [newId]: the create row goes,
  /// later rows and the stored playlist move to [newId], in one transaction.
  static Future<void> _rekey(
      AppDatabase db, int rowId, String localId, String newId) async {
    await db.transaction(() async {
      await db.deletePendingChange(rowId);
      for (final later in await db.getPendingChanges()) {
        final p = jsonDecode(later.payloadJson) as Map<String, dynamic>;
        if (p['playlistId'] == localId) {
          await db.updatePendingPayload(later.id, {...p, 'playlistId': newId});
        }
      }
      await db.renameLocalPlaylist(localId, newId);
    });
    _serverIds[localId] = newId;
    await DownloadRegistry.instance.replacePlaylistId(localId, newId);
  }

  /// Playlists with changes still waiting to be sent.
  static Future<Set<String>> pendingPlaylistIds(AppDatabase db) async => {
        for (final row in await db.getPendingChanges())
          if (row.kind != favorite)
            (jsonDecode(row.payloadJson) as Map<String, dynamic>)[
                row.kind == createPlaylist ? 'localId' : 'playlistId'] as String,
      };

  /// Whether likes are still waiting to be sent.
  static Future<bool> hasPendingFavorites(AppDatabase db) async =>
      (await db.getPendingChanges()).any((row) => row.kind == favorite);
}
