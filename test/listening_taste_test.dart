import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riffhouse/audio/queue_order.dart';
import 'package:riffhouse/database/app_database.dart';
import 'package:riffhouse/models/jellyfin_models.dart';
import 'package:riffhouse/providers/library_provider.dart';
import 'package:riffhouse/services/backup_service.dart';
import 'package:riffhouse/services/jellyfin_service.dart';
import 'package:riffhouse/services/listening_taste.dart';
import 'package:riffhouse/services/play_reporter.dart';
import 'package:riffhouse/services/playlist_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

JellyfinTrack _track(String id, String artist, [String genre = 'Rock']) =>
    JellyfinTrack(
      id: id,
      name: id,
      artists: [artist],
      albumArtist: artist,
      albumId: 'al',
      albumName: 'Al',
      genres: [if (genre.isNotEmpty) genre],
      durationMs: 1000,
      serverId: 's',
    );

void main() {
  late AppDatabase db;
  late PlaylistService service;
  final start = DateTime.now().subtract(const Duration(days: 2));
  DateTime at(int minutes) => start.add(Duration(minutes: minutes));

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    SharedPreferences.setMockInitialValues({PlayReporter.enabledKey: false});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    service = PlaylistService(
        db, JellyfinService(serverUrl: 'http://localhost', accessToken: 't'));
  });
  tearDown(() => db.close());

  Future<ListeningTaste> taste() async => ListeningTaste.from(
      await db.getAllPlays(), await db.getAllPlaybackRecords());

  test('a song counts at halfway or 30 seconds, whichever is less', () {
    expect(listenMark(const Duration(minutes: 4)), const Duration(seconds: 30));
    expect(listenMark(const Duration(seconds: 40)), const Duration(seconds: 20));
  });

  test('a song skipped early is passed over: 1 and 3 are linked', () async {
    await db.addPlay('1', at(0));
    await service.recordSkip('2', counted: false);
    await db.addPlay('3', at(4));
    final t = await taste();
    expect(t.linkCounts(['1']), {'3': 1});
    expect(t.linkCounts(['3']), {'1': 1});
    expect(t.linkCounts(['2']), isEmpty);
  });

  test('links add up, but not across a break or to the song itself', () async {
    await db.addPlays([
      ('a', at(0)), ('b', at(4)), // linked
      ('b', at(8)), // repeat
      ('c', at(60)), // later
      ('b', at(200)), ('a', at(204)), // linked again
    ]);
    expect((await taste()).linkCounts(['a']), {'b': 2});
    expect((await taste()).linkCounts(['c']), isEmpty);
  });

  test('both kinds of skip make up the skip rate, from two on', () async {
    await service.recordPlay('a');
    await service.recordSkip('a', counted: true);
    expect((await db.getAllPlays()).single.skipped, isTrue);
    expect((await taste()).skipRate('a'), 0);
    await service.recordSkip('a', counted: false);
    expect((await taste()).skipRate('a'), 1);
  });

  test('continuing favours linked songs but keeps room for others', () async {
    final library = [
      for (var i = 0; i < 300; i++) _track('t$i', 'artist$i'),
    ];
    // t0 has been followed by each of t1..t10, twice.
    await db.addPlays([
      for (var i = 0; i < 20; i++) ...[
        ('t0', at(i * 60)),
        ('t${1 + i % 10}', at(i * 60 + 4)),
      ],
    ]);
    final linked = {for (var i = 1; i <= 10; i++) 't$i'};
    for (var run = 0; run < 20; run++) {
      final picks = await service.getRecommendedTracksForPlaylist(
          playlistTracks: [library.first], libraryTracks: library);
      expect(picks, hasLength(5));
      expect(picks.where((t) => linked.contains(t.id)), hasLength(3));
    }
  });

  test('the Daily Mix leans to linked songs and away from skipped ones',
      () async {
    final library = [
      for (var i = 0; i < 10; i++) _track('t$i', 'artist$i'),
      for (var i = 0; i < 30; i++) _track('u$i', 'unplayed$i'),
    ];
    await db.addPlays([
      ('now', at(0)), ('t0', at(4)), //
      ('now', at(60)), ('t0', at(64)),
    ]);
    // One listen short of heavy, so t0 competes with the other t songs.
    await db.customStatement("DELETE FROM plays WHERE jellyfin_id = 't0' "
        'AND id = (SELECT MAX(id) FROM plays)');
    for (var i = 0; i < 10; i++) {
      await db.upsertPlaybackRecord(PlaybackRecordsCompanion.insert(
          jellyfinId: 't$i',
          playCount: const Value(5),
          skipCount: Value(i == 1 ? 20 : 0),
          lastPlayedAt: at(0)));
    }
    final t = await taste();
    expect(t.linkCounts(['now']), {'t0': 1});
    expect(t.skipRate('t1'), 0.8);

    final seen = <String, int>{};
    for (var run = 0; run < 400; run++) {
      for (final t
          in await service.getSmartMix(count: 4, libraryTracks: library)) {
        seen.update(t.id, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    final plain = [for (var i = 2; i < 10; i++) seen['t$i'] ?? 0]
            .reduce((a, b) => a + b) /
        8;
    expect(seen['t0'], greaterThan(plain * 1.3));
    expect(seen['t1'] ?? 0, lessThan(plain * 0.8));
    expect(seen.keys.where((id) => id.startsWith('u')).length, 30,
        reason: 'new songs keep coming');
  });

  group('artist radio', () {
    List<JellyfinTrack> by(String artist, int n, [String genre = 'Rock']) =>
        [for (var i = 0; i < n; i++) _track('$artist-$i', artist, genre)];

    test('a third the artist, the rest similar, no unrelated songs', () async {
      final library = [
        ...by('Star', 50),
        for (var i = 0; i < 12; i++) ...by('rock$i', 10),
        for (var i = 0; i < 12; i++) ...by('jazz$i', 10, 'Jazz'),
      ];
      for (var run = 0; run < 20; run++) {
        final radio =
            await service.getArtistRadio(artist: 'star', libraryTracks: library);
        expect(radio.map((t) => t.id).toSet(), hasLength(30));
        expect(radio.first.artists, ['Star']);
        final counts = <String, int>{};
        for (final t in radio) {
          counts.update(t.artists.first, (n) => n + 1, ifAbsent: () => 1);
        }
        expect(counts.remove('Star'), 10);
        expect(counts.keys.every((a) => a.startsWith('rock')), isTrue);
        expect(counts.values.every((n) => n <= 3), isTrue);
      }
    });

    test('links bring in artists that share no genre', () async {
      final library = [
        ...by('Star', 20, ''),
        ...by('Friend', 5, 'Jazz'),
        ...by('Stranger', 5, 'Jazz'),
      ];
      await db.addPlays([('Star-0', at(0)), ('Friend-0', at(4))]);
      final radio =
          await service.getArtistRadio(artist: 'Star', libraryTracks: library);
      final artists = radio.map((t) => t.artists.first).toList();
      expect(artists.where((a) => a == 'Friend'), hasLength(3));
      expect(artists, isNot(contains('Stranger')));
      expect(artists.where((a) => a == 'Star'), hasLength(20));
    });

    test('an unknown artist gives nothing', () async {
      expect(
          await service.getArtistRadio(
              artist: 'Nobody', libraryTracks: by('Star', 3)),
          isEmpty);
    });

    test('any name survives being a mix type', () {
      for (final name in ['AC/DC', '100% Björk?', 'Genre_#1 & Co+', '椎名林檎']) {
        final mix = artistRadioMix(name);
        expect(artistOfRadio(mix), name);
        expect(Uri.decodeComponent(mix), mix);
        expect(mix, isNot(contains('/')));
      }
      expect(artistOfRadio('genre_Rock'), isNull);
    });
  });

  test('updating keeps the plays already logged', () async {
    final old = AppDatabase.forTesting(NativeDatabase.memory(setup: (raw) {
      raw.execute('CREATE TABLE plays (id INTEGER NOT NULL PRIMARY KEY '
          'AUTOINCREMENT, jellyfin_id TEXT NOT NULL, played_at INTEGER NOT '
          'NULL, UNIQUE (jellyfin_id, played_at))');
      raw.execute("INSERT INTO plays (jellyfin_id, played_at) VALUES ('a', 1)");
      raw.execute('PRAGMA user_version = 6');
    }));
    addTearDown(old.close);
    final play = (await old.getAllPlays()).single;
    expect((play.jellyfinId, play.skipped), ('a', false));
  });

  test('updating works after an older version was installed in between',
      () async {
    final old = AppDatabase.forTesting(NativeDatabase.memory(setup: (raw) {
      raw.execute('CREATE TABLE plays (id INTEGER NOT NULL PRIMARY KEY '
          'AUTOINCREMENT, jellyfin_id TEXT NOT NULL, played_at INTEGER NOT '
          'NULL, skipped INTEGER NOT NULL DEFAULT 0, '
          'UNIQUE (jellyfin_id, played_at))');
      raw.execute('INSERT INTO plays (jellyfin_id, played_at, skipped) '
          "VALUES ('a', 1, 1)");
      raw.execute('PRAGMA user_version = 6');
    }));
    addTearDown(old.close);
    expect((await old.getAllPlays()).single.skipped, isTrue);
  });

  test('a backup keeps which plays were skipped', () async {
    final prefs = await SharedPreferences.getInstance();
    await db.addPlays([('a', at(0)), ('b', at(4))]);
    await service.recordSkip('b', counted: true);
    final backup = await BackupService(db).exportJson(prefs);
    final fresh = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(fresh.close);
    await BackupService(fresh).restoreJson(backup, prefs);
    expect([for (final p in await fresh.getAllPlays()) (p.jellyfinId, p.skipped)],
        [('a', false), ('b', true)]);
  });
}
