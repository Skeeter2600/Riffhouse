import 'dart:convert';
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;

import '../utils/app_paths.dart';

part 'app_database.g.dart';

// ─── Table Definitions ────────────────────────────────────────────────────────

/// Tracks that have been downloaded for offline use
class CachedTracks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get jellyfinId => text().unique()();
  TextColumn get localPath => text()();
  IntColumn get sizeBytes => integer()();
  DateTimeColumn get cachedAt => dateTime()();
}

/// Playback history and statistics per track
class PlaybackRecords extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get jellyfinId => text().unique()();
  IntColumn get playCount => integer().withDefault(const Constant(0))();
  IntColumn get skipCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastPlayedAt => dateTime()();
}

/// Locally cached playlists synced from/to Jellyfin
class LocalPlaylists extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get jellyfinId => text().unique()();
  TextColumn get name => text()();
  TextColumn get trackIdsJson => text()(); // JSON-encoded List<String>
  DateTimeColumn get lastSyncedAt => dateTime()();
}

/// Saved server connection config
class ServerConfigs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get serverUrl => text()();
  TextColumn get userId => text()();
  TextColumn get username => text()();
  TextColumn get accessToken => text()();

  /// Which kind of server this is (`ServerType.id`). Sign-ins saved before
  /// other servers were supported are Jellyfin.
  TextColumn get serverType => text().withDefault(const Constant('jellyfin'))();
}

/// Metadata cache for all library tracks fetched from Jellyfin
class LocalTracks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get jellyfinId => text().unique()();
  TextColumn get name => text()();
  TextColumn get artistsJson => text()(); // JSON-encoded List<String>
  TextColumn get albumArtist => text()();
  TextColumn get albumId => text()();
  TextColumn get albumName => text()();
  TextColumn get genresJson => text()(); // JSON-encoded List<String>
  IntColumn get durationMs => integer()();
  TextColumn get serverId => text()();
  TextColumn get imageTag => text().nullable()();
  DateTimeColumn get dateCreated => dateTime().nullable()();
}

/// Playlist edits and likes made while the server was unreachable, waiting
/// to be sent (oldest first) by `PendingChangeSync`.
class PendingChanges extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get kind => text()();
  TextColumn get payloadJson => text()();

  /// The account the change was made in (`MusicService.ownerOf`); it is
  /// only ever sent to that account.
  TextColumn get owner => text()();
  DateTimeColumn get createdAt => dateTime()();
}


/// Podcast episodes the user downloaded; the audio file itself lives in the
/// audio cache under `podcast_<guid>`.
class DownloadedEpisodes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get guid => text().unique()();
  TextColumn get feedId => text()();
  TextColumn get title => text()();
  TextColumn get description => text()();
  TextColumn get streamUrl => text()();
  TextColumn get imageUrl => text()();
  TextColumn get podcastTitle => text()();
  TextColumn get podcastPublisher => text()();
  DateTimeColumn get pubDate => dateTime()();
  IntColumn get durationMs => integer()();
  DateTimeColumn get downloadedAt => dateTime()();
}

/// One row per listen, kept for good. The basis for "what am I playing
/// lately" (Heavy Rotation, frequently played); [PlaybackRecords] keeps the
/// all-time totals.
class Plays extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get jellyfinId => text()();
  DateTimeColumn get playedAt => dateTime()();

  /// Played long enough to count, then skipped before the end.
  BoolColumn get skipped => boolean().withDefault(const Constant(false))();

  // The same listen imported twice (old timestamp list, a restored backup)
  // is stored once.
  @override
  List<Set<Column>> get uniqueKeys => [
        {jellyfinId, playedAt},
      ];
}

// ─── Database ─────────────────────────────────────────────────────────────────

@DriftDatabase(tables: [
  CachedTracks,
  PlaybackRecords,
  LocalPlaylists,
  ServerConfigs,
  LocalTracks,
  PendingChanges,
  DownloadedEpisodes,
  Plays,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(localTracks);
          }
          if (from < 3) {
            // Adds a column with a default; existing rows are untouched.
            await m.addColumn(serverConfigs, serverConfigs.serverType);
          }
          if (from < 4) {
            // A new, empty table; nothing existing is touched.
            await m.createTable(pendingChanges);
          }
          if (from < 5) {
            // A new, empty table; nothing existing is touched.
            await m.createTable(downloadedEpisodes);
          }
          if (from < 6) {
            // A new, empty table; nothing existing is touched.
            await m.createTable(plays);
          } else if (from < 7) {
            // Adds a column with a default; existing rows are untouched. It is
            // already there if an older version was installed over this one.
            final columns =
                await customSelect('PRAGMA table_info(plays)').get();
            if (!columns.any((c) => c.read<String>('name') == 'skipped')) {
              await m.addColumn(plays, plays.skipped);
            }
          }
        },
      );

  // ── CachedTracks ────────────────────────────────────────────────────────────

  Future<CachedTrack?> getCachedTrack(String jellyfinId) =>
      (select(cachedTracks)..where((t) => t.jellyfinId.equals(jellyfinId)))
          .getSingleOrNull();

  Future<List<CachedTrack>> getAllCachedTracks() => select(cachedTracks).get();

  // Upserts target the unique jellyfinId column: insertOnConflictUpdate only
  // handles conflicts on the autoincrement primary key, which callers rarely set.
  Future<void> upsertCachedTrack(CachedTracksCompanion entry) =>
      into(cachedTracks).insert(
        entry,
        onConflict: DoUpdate((_) => entry, target: [cachedTracks.jellyfinId]),
      );

  Future<int> deleteCachedTrack(String jellyfinId) =>
      (delete(cachedTracks)..where((t) => t.jellyfinId.equals(jellyfinId)))
          .go();

  Future<int> getTotalCacheSizeBytes() async {
    final rows = await select(cachedTracks).get();
    return rows.fold<int>(0, (sum, row) => sum + row.sizeBytes);
  }

  // ── PlaybackRecords ──────────────────────────────────────────────────────────

  Future<PlaybackRecord?> getPlaybackRecord(String jellyfinId) =>
      (select(playbackRecords)..where((t) => t.jellyfinId.equals(jellyfinId)))
          .getSingleOrNull();

  Future<List<PlaybackRecord>> getAllPlaybackRecords() =>
      select(playbackRecords).get();

  Future<void> upsertPlaybackRecord(PlaybackRecordsCompanion entry) =>
      into(playbackRecords).insert(
        entry,
        onConflict: DoUpdate((_) => entry, target: [playbackRecords.jellyfinId]),
      );

  Future<void> incrementPlayCount(String jellyfinId) async {
    final existing = await getPlaybackRecord(jellyfinId);
    if (existing != null) {
      await (update(playbackRecords)
            ..where((t) => t.jellyfinId.equals(jellyfinId)))
          .write(PlaybackRecordsCompanion(
        playCount: Value(existing.playCount + 1),
        lastPlayedAt: Value(DateTime.now()),
      ));
    } else {
      await into(playbackRecords).insert(PlaybackRecordsCompanion(
        jellyfinId: Value(jellyfinId),
        playCount: const Value(1),
        skipCount: const Value(0),
        lastPlayedAt: Value(DateTime.now()),
      ));
    }
  }

  Future<void> incrementSkipCount(String jellyfinId) async {
    final existing = await getPlaybackRecord(jellyfinId);
    if (existing != null) {
      await (update(playbackRecords)
            ..where((t) => t.jellyfinId.equals(jellyfinId)))
          .write(PlaybackRecordsCompanion(
        skipCount: Value(existing.skipCount + 1),
      ));
    } else {
      await into(playbackRecords).insert(PlaybackRecordsCompanion(
        jellyfinId: Value(jellyfinId),
        playCount: const Value(0),
        skipCount: const Value(1),
        lastPlayedAt: Value(DateTime.now()),
      ));
    }
  }

  // ── Plays ─────────────────────────────────────────────────────────────────

  /// Logs listens; ones already logged (same track, same second) are skipped.
  Future<void> addPlays(Iterable<(String, DateTime)> entries) =>
      batch((b) => b.insertAll(
            plays,
            [
              for (final (id, at) in entries)
                PlaysCompanion.insert(jellyfinId: id, playedAt: at),
            ],
            mode: InsertMode.insertOrIgnore,
          ));

  Future<void> addPlay(String jellyfinId, DateTime playedAt) =>
      addPlays([(jellyfinId, playedAt)]);

  /// Marks logged listens as skipped before the end.
  Future<void> markPlaysSkipped(Iterable<(String, DateTime)> entries) =>
      batch((b) {
        for (final (id, at) in entries) {
          b.update(plays, const PlaysCompanion(skipped: Value(true)),
              where: (t) => t.jellyfinId.equals(id) & t.playedAt.equals(at));
        }
      });

  Future<Play?> getLastPlay(String jellyfinId) => (select(plays)
        ..where((t) => t.jellyfinId.equals(jellyfinId))
        ..orderBy([(t) => OrderingTerm.desc(t.playedAt)])
        ..limit(1))
      .getSingleOrNull();

  Future<List<Play>> getAllPlays() =>
      (select(plays)..orderBy([(t) => OrderingTerm.asc(t.playedAt)])).get();

  /// Listens per track since [since].
  Future<Map<String, int>> playCountsSince(DateTime since) async {
    final n = plays.id.count();
    final rows = await (selectOnly(plays)
          ..addColumns([plays.jellyfinId, n])
          ..where(plays.playedAt.isBiggerOrEqualValue(since))
          ..groupBy([plays.jellyfinId]))
        .get();
    return {for (final r in rows) r.read(plays.jellyfinId)!: r.read(n)!};
  }

  /// Returns up to [limit] playback records sorted by most-recently-played.
  Future<List<PlaybackRecord>> getRecentPlaybackRecords({int limit = 30}) =>
      (select(playbackRecords)
            ..orderBy([(t) => OrderingTerm.desc(t.lastPlayedAt)])
            ..limit(limit))
          .get();

  // ── LocalPlaylists ───────────────────────────────────────────────────────────

  Future<List<LocalPlaylist>> getAllLocalPlaylists() =>
      select(localPlaylists).get();

  Future<LocalPlaylist?> getLocalPlaylist(String jellyfinId) =>
      (select(localPlaylists)..where((t) => t.jellyfinId.equals(jellyfinId)))
          .getSingleOrNull();

  Future<void> upsertLocalPlaylist(LocalPlaylistsCompanion entry) {
    // Never rewrite the primary key on conflict; the row is matched by jellyfinId.
    final update = entry.copyWith(id: const Value.absent());
    return into(localPlaylists).insert(
      entry,
      onConflict: DoUpdate((_) => update, target: [localPlaylists.jellyfinId]),
    );
  }

  /// Records a playlist seen on the server. A new row starts with an empty
  /// track list; an existing row only gets its name and sync time updated,
  /// so a list stored meanwhile (by pruning or an edit) is never overwritten.
  Future<void> upsertServerPlaylist(String jellyfinId, String name) {
    final now = DateTime.now();
    return into(localPlaylists).insert(
      LocalPlaylistsCompanion.insert(
        jellyfinId: jellyfinId,
        name: name,
        trackIdsJson: '[]',
        lastSyncedAt: now,
      ),
      onConflict: DoUpdate(
        (_) => LocalPlaylistsCompanion(
          name: Value(name),
          lastSyncedAt: Value(now),
        ),
        target: [localPlaylists.jellyfinId],
      ),
    );
  }

  Future<int> deleteLocalPlaylist(String jellyfinId) =>
      (delete(localPlaylists)..where((t) => t.jellyfinId.equals(jellyfinId)))
          .go();

  /// Moves the row of [oldId] to [newId] (a playlist made offline that now
  /// exists on the server). A placeholder row a sync may already have made
  /// for [newId] is replaced.
  Future<void> renameLocalPlaylist(String oldId, String newId) =>
      transaction(() async {
        if (await getLocalPlaylist(oldId) == null) return;
        await deleteLocalPlaylist(newId);
        await (update(localPlaylists)..where((t) => t.jellyfinId.equals(oldId)))
            .write(LocalPlaylistsCompanion(jellyfinId: Value(newId)));
      });

  // ── PendingChanges ──────────────────────────────────────────────────────────

  Future<int> addPendingChange(String kind, Map<String, dynamic> payload,
          {required String owner}) =>
      into(pendingChanges).insert(PendingChangesCompanion.insert(
        kind: kind,
        payloadJson: jsonEncode(payload),
        owner: owner,
        createdAt: DateTime.now(),
      ));

  /// Queued changes, oldest first; only [owner]'s when given.
  Future<List<PendingChange>> getPendingChanges({String? owner}) {
    final query = select(pendingChanges)
      ..orderBy([(t) => OrderingTerm.asc(t.id)]);
    if (owner != null) query.where((t) => t.owner.equals(owner));
    return query.get();
  }

  Future<void> deletePendingChange(int id) =>
      (delete(pendingChanges)..where((t) => t.id.equals(id))).go();

  Future<void> updatePendingPayload(int id, Map<String, dynamic> payload) =>
      (update(pendingChanges)..where((t) => t.id.equals(id)))
          .write(PendingChangesCompanion(payloadJson: Value(jsonEncode(payload))));

  // ── DownloadedEpisodes ──────────────────────────────────────────────────────

  Future<List<DownloadedEpisode>> getAllDownloadedEpisodes() =>
      select(downloadedEpisodes).get();

  Future<void> upsertDownloadedEpisode(DownloadedEpisodesCompanion entry) =>
      into(downloadedEpisodes).insert(
        entry,
        onConflict: DoUpdate((_) => entry.copyWith(id: const Value.absent()),
            target: [downloadedEpisodes.guid]),
      );

  Future<int> deleteDownloadedEpisode(String guid) =>
      (delete(downloadedEpisodes)..where((t) => t.guid.equals(guid))).go();

  // ── ServerConfig ─────────────────────────────────────────────────────────────

  Future<ServerConfig?> getServerConfig() =>
      select(serverConfigs).getSingleOrNull();

  Future<void> saveServerConfig(ServerConfigsCompanion config) async {
    await delete(serverConfigs).go();
    await into(serverConfigs).insert(config);
  }

  Future<void> clearServerConfig() => delete(serverConfigs).go();

  // ── LocalTracks ─────────────────────────────────────────────────────────────

  Future<LocalTrack?> getLocalTrack(String jellyfinId) =>
      (select(localTracks)..where((t) => t.jellyfinId.equals(jellyfinId)))
          .getSingleOrNull();

  Future<List<LocalTrack>> getAllLocalTracks() => select(localTracks).get();

  Future<void> upsertLocalTrack(LocalTracksCompanion entry) =>
      into(localTracks).insert(
        entry,
        onConflict: DoUpdate((_) => entry, target: [localTracks.jellyfinId]),
      );

  Future<void> bulkInsertLocalTracks(List<LocalTracksCompanion> entries) async {
    await batch((batch) {
      for (final entry in entries) {
        batch.insert(
          localTracks,
          entry,
          onConflict: DoUpdate((_) => entry, target: [localTracks.jellyfinId]),
        );
      }
    });
  }

  Future<int> deleteLocalTrack(String jellyfinId) =>
      (delete(localTracks)..where((t) => t.jellyfinId.equals(jellyfinId)))
          .go();

  Future<void> clearLocalTracks() => delete(localTracks).go();
}

// ─── Connection helper ────────────────────────────────────────────────────────

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await appDataDirectory();
    final file = File(p.join(dbFolder.path, 'riffhouse.db'));
    return NativeDatabase(
      file,
      setup: (database) {
        database.execute('PRAGMA journal_mode=WAL;');
        database.execute('PRAGMA busy_timeout=5000;');
      },
    );
  });
}
