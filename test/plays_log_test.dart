import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riffhouse/database/app_database.dart';
import 'package:riffhouse/models/jellyfin_models.dart';
import 'package:riffhouse/services/backup_service.dart';
import 'package:riffhouse/services/jellyfin_service.dart';
import 'package:riffhouse/services/play_reporter.dart';
import 'package:riffhouse/services/playlist_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

JellyfinTrack _track(String id) => JellyfinTrack(
      id: id,
      name: id,
      artists: const ['A'],
      albumArtist: 'A',
      albumId: 'al',
      albumName: 'Al',
      genres: const ['Rock'],
      durationMs: 1000,
      serverId: 's',
    );

void main() {
  late AppDatabase db;
  late PlaylistService service;
  final now = DateTime.now();
  DateTime daysAgo(int d) => now.subtract(Duration(days: d));

  setUp(() {
    // No server calls from these tests.
    SharedPreferences.setMockInitialValues({PlayReporter.enabledKey: false});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    service = PlaylistService(
        db, JellyfinService(serverUrl: 'http://localhost', accessToken: 't'));
  });
  tearDown(() => db.close());

  Future<void> allTime(String id, int plays) =>
      db.upsertPlaybackRecord(PlaybackRecordsCompanion(
        jellyfinId: Value(id),
        playCount: Value(plays),
        skipCount: const Value(0),
        lastPlayedAt: Value(daysAgo(100)),
      ));

  test('each play is logged with its time and still counts all-time',
      () async {
    // Times are stored to the second, so two plays of one track need
    // different seconds; a real listen is always longer than that.
    await db.addPlay('t1', daysAgo(3));
    await service.recordPlay('t1');
    await service.recordPlay('t2');

    final plays = await db.getAllPlays();
    expect(plays.map((p) => p.jellyfinId), ['t1', 't1', 't2']);
    expect(plays.last.playedAt.difference(DateTime.now()).inMinutes.abs(),
        lessThan(1));
    expect((await db.getPlaybackRecord('t1'))!.playCount, 1);
    expect(await service.getRecentPlayCounts(), {'t1': 2, 't2': 1});
  });

  test('recent counts only include listens inside the 21-day window',
      () async {
    await db.addPlays([
      ('t1', daysAgo(1)),
      ('t1', daysAgo(20)),
      ('t1', daysAgo(22)),
      ('t2', daysAgo(40)),
    ]);
    expect(await service.getRecentPlayCounts(), {'t1': 2});
  });

  test('the same listen logged twice is stored once', () async {
    final at = DateTime(2026, 11, 1, 12);
    await db.addPlays([('t1', at), ('t1', at)]);
    await db.addPlay('t1', at);
    expect(await db.getAllPlays(), hasLength(1));
  });

  test('Heavy Rotation follows recent listening, not all-time totals',
      () async {
    // Played to death months ago, nothing since.
    await allTime('old', 50);
    await db.addPlays([for (var i = 0; i < 50; i++) ('old', daysAgo(30 + i))]);
    // In rotation now.
    await allTime('new', 3);
    await db.addPlays([('new', daysAgo(1)), ('new', daysAgo(2)), ('new', daysAgo(3))]);
    await allTime('once', 1);
    await db.addPlay('once', daysAgo(5));

    final mix = await service.getHeavyRotation(
        libraryTracks: [_track('old'), _track('new'), _track('once'), _track('x')]);

    expect(mix.map((t) => t.id).toSet(), {'new', 'once'});
  });

  test('Heavy Rotation falls back to all-time favourites when nothing is recent',
      () async {
    await allTime('a', 9);
    await allTime('b', 4);
    final mix = await service.getHeavyRotation(
        libraryTracks: [_track('a'), _track('b'), _track('c')]);
    expect(mix.map((t) => t.id).toSet(), {'a', 'b'});
  });

  test('Daily Mix heavy picks are tracks played repeatedly lately', () async {
    // 'lately' has 2 recent listens; 'past' has many all-time plays only.
    await allTime('lately', 2);
    await db.addPlays([('lately', daysAgo(1)), ('lately', daysAgo(2))]);
    await allTime('past', 40);
    final library = [
      _track('lately'),
      _track('past'),
      for (var i = 0; i < 40; i++) _track('u$i'),
    ];
    // Heavy is 25% of 4 = 1 slot; low 1; unplayed 2.
    for (var run = 0; run < 5; run++) {
      final mix =
          await service.getSmartMix(count: 4, libraryTracks: library);
      final ids = mix.map((t) => t.id).toSet();
      expect(ids, containsAll(['lately', 'past']));
    }
  });

  test('timestamps kept in settings by older versions are imported, never lost',
      () async {
    final recent = daysAgo(2).millisecondsSinceEpoch;
    final older = daysAgo(60).millisecondsSinceEpoch;
    SharedPreferences.setMockInitialValues({
      PlayReporter.enabledKey: false,
      'track_play_timestamps_v1': jsonEncode({
        't1': [recent, older],
        't2': [recent],
      }),
    });

    expect(await service.getRecentPlayCounts(), {'t1': 1, 't2': 1});
    expect(await db.getAllPlays(), hasLength(3));
    final prefs = await SharedPreferences.getInstance();
    // The old copy is kept, untouched.
    expect(prefs.getString('track_play_timestamps_v1'), isNotNull);

    // A later run (or a restored old backup) never doubles them.
    await PlaylistService(
            db, JellyfinService(serverUrl: 'http://localhost', accessToken: 't'))
        .importLegacyPlayTimestamps();
    expect(await db.getAllPlays(), hasLength(3));
  });

  test('backups carry the plays log and restoring merges it', () async {
    final prefs = await SharedPreferences.getInstance();
    await db.addPlays([('t1', DateTime(2026, 11, 1)), ('t2', DateTime(2026, 11, 2))]);
    final backup = await BackupService(db).exportJson(prefs);

    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    addTearDown(
        () => driftRuntimeOptions.dontWarnAboutMultipleDatabases = false);
    final fresh = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(fresh.close);
    await fresh.addPlay('t3', DateTime(2026, 11, 3));
    await BackupService(fresh).restoreJson(backup, prefs);
    await BackupService(fresh).restoreJson(backup, prefs);

    expect(
      (await fresh.getAllPlays()).map((p) => (p.jellyfinId, p.playedAt)),
      [
        ('t1', DateTime(2026, 11, 1)),
        ('t2', DateTime(2026, 11, 2)),
        ('t3', DateTime(2026, 11, 3)),
      ],
    );
  });
}
