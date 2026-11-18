import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../database/app_database.dart';
import '../services/music_service.dart';
import '../utils/log.dart';
import 'download_registry.dart';

/// Sends the playlist edits and likes made while the server was unreachable
/// (the `PendingChanges` table), oldest first.
///
/// Each row is deleted as soon as the server accepted it, so a flush that
/// stops halfway never sends a change twice. On the first failure it stops
/// and the rest waits for the next flush. A refused change is kept, except a
/// playlist edit when the session is valid and the server confirms the
/// playlist is gone or already has the wanted outcome. Each row
/// belongs to the account it was made in and is only sent to that account;
/// rows of other accounts are left alone.
class PendingChangeSync {
  PendingChangeSync._();

  static const createPlaylist = 'createPlaylist';
  static const addTrack = 'addTrack';
  static const removeTrack = 'removeTrack';
  static const favorite = 'favorite';

  /// Prefix of the id a playlist created offline has until it is sent.
  static const localPrefix = 'local_';

  static Future<void>? _running;
  static (MusicService, AppDatabase)? _again;

  /// Bumped when a flush created or removed a playlist, so lists of
  /// playlists can reload.
  static final ValueNotifier<int> playlistsChanged = ValueNotifier(0);

  /// Local playlist ids already created on the server, to their server ids.
  /// Screens opened before the flush may still use the local id.
  static final Map<String, String> _serverIds = {};

  static String serverIdFor(String playlistId) =>
      _serverIds[playlistId] ?? playlistId;

  /// Sends what is pending. A call while a flush runs waits for that one,
  /// which then goes round once more so nothing queued meanwhile is left.
  static Future<void> flush(MusicService service, AppDatabase db) {
    if (!service.isSignedIn) return Future.value();
    if (_running != null) {
      _again = (service, db);
      return _running!;
    }
    return _running = _loop(service, db);
  }

  static Future<void> _loop(MusicService service, AppDatabase db) async {
    try {
      (MusicService, AppDatabase)? next = (service, db);
      while (next != null) {
        _again = null;
        await _flush(next.$1, next.$2);
        next = _again;
      }
    } finally {
      _running = null;
    }
  }

  static Future<void> _flush(MusicService service, AppDatabase db) async {
    final owner = MusicService.ownerOf(service);
    try {
      while (true) {
        final rows = await db.getPendingChanges(owner: owner);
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
        // shortcut: if the app dies between the server creating the playlist
        // and this re-key, the next flush creates it again. Rare, and the
        // cost is a duplicate playlist the user can delete (ruled acceptable).
        await _rekey(db, row, localId, newId);
        return true;
      case addTrack:
      case removeTrack:
        final playlistId = serverIdFor(p['playlistId'] as String);
        final trackId = p['trackId'] as String;
        final ok = row.kind == addTrack
            ? await service.addTrackToPlaylist(playlistId, trackId)
            : await service.removeTrackFromPlaylist(playlistId, trackId);
        if (!ok) {
          final settled = await _refusalSettled(
              service, playlistId, trackId, row.kind == addTrack);
          if (settled == null) return false;
          logDebug('[PendingChangeSync] $settled; '
              'dropped ${row.kind} ${row.payloadJson}');
        }
        await db.deletePendingChange(row.id);
        return true;
      case favorite:
        // A refused like is kept: sending it again is harmless.
        final ok = await service.setFavorite(
            p['trackId'] as String, p['value'] as bool);
        if (!ok) return false;
        await db.deletePendingChange(row.id);
        return true;
      default:
        // Never block the whole queue on a change this version can't send.
        logDebug('[PendingChangeSync] unknown change ${row.kind} '
            '${row.payloadJson}; dropped');
        await db.deletePendingChange(row.id);
        return true;
    }
  }

  /// Services answer false for any failure (timeouts, server errors, an
  /// expired sign-in), so a refused edit only counts as settled, with a
  /// valid session, when the playlist is confirmed gone or the server's
  /// live track list already shows the wanted outcome. Returns why it is
  /// settled, or null to keep the row.
  static Future<String?> _refusalSettled(MusicService service,
      String playlistId, String trackId, bool add) async {
    try {
      if (await service.checkSession() != SessionStatus.valid) return null;
      final exists = await service.playlistExists(playlistId);
      if (exists == false) return 'playlist $playlistId is gone';
      if (exists != true) return null;
      final ids = await service.livePlaylistTrackIds(playlistId);
      if (ids == null || ids.contains(trackId) != add) return null;
      return add ? 'track already in the playlist' : 'track already removed';
    } catch (_) {
      return null;
    }
  }

  /// The playlist now exists on the server as [newId]: the create row goes,
  /// later rows and the stored playlist move to [newId], in one transaction.
  static Future<void> _rekey(
      AppDatabase db, PendingChange row, String localId, String newId) async {
    // Edits made from now on go to the server playlist.
    _serverIds[localId] = newId;
    Future<void> redirect() async {
      for (final later in await db.getPendingChanges(owner: row.owner)) {
        final p = jsonDecode(later.payloadJson) as Map<String, dynamic>;
        if (p['playlistId'] == localId) {
          await db.updatePendingPayload(later.id, {...p, 'playlistId': newId});
        }
      }
    }

    await db.transaction(() async {
      await db.deletePendingChange(row.id);
      await redirect();
      await db.renameLocalPlaylist(localId, newId);
    });
    // An edit that read the local id just before may have been stored in
    // the meantime; move it too, so it doesn't rely on the in-memory map
    // (which a restart forgets).
    await redirect();
    await DownloadRegistry.instance.replacePlaylistId(localId, newId);
    playlistsChanged.value++;
  }

  /// The playlist a queued row is about, if any.
  static String? _playlistOf(PendingChange row) {
    if (row.kind != createPlaylist &&
        row.kind != addTrack &&
        row.kind != removeTrack) {
      return null;
    }
    final p = jsonDecode(row.payloadJson) as Map<String, dynamic>;
    return p[row.kind == createPlaylist ? 'localId' : 'playlistId'] as String?;
  }

  /// Playlists of [owner] with changes still waiting to be sent.
  static Future<Set<String>> pendingPlaylistIds(
          AppDatabase db, String owner) async =>
      {
        for (final row in await db.getPendingChanges(owner: owner))
          if (_playlistOf(row) case final id?) id,
      };

  /// Whether likes of [owner] are still waiting to be sent.
  static Future<bool> hasPendingFavorites(AppDatabase db, String owner) async =>
      (await db.getPendingChanges(owner: owner))
          .any((row) => row.kind == favorite);

  /// Forgets a playlist made offline that was never sent: its queued create
  /// and edits, its stored list and its downloaded mark. Nothing is sent.
  static Future<void> discardLocalPlaylist(
      AppDatabase db, String localId) async {
    await db.transaction(() async {
      for (final row in await db.getPendingChanges()) {
        if (_playlistOf(row) == localId) await db.deletePendingChange(row.id);
      }
      await db.deleteLocalPlaylist(localId);
    });
    await DownloadRegistry.instance.forgetPlaylist(localId);
    playlistsChanged.value++;
  }
}
