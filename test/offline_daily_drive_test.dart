import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riffhouse/database/app_database.dart';
import 'package:riffhouse/models/daily_mix_config.dart';
import 'package:riffhouse/models/jellyfin_models.dart';
import 'package:riffhouse/offline/playability.dart';
import 'package:riffhouse/providers/library_provider.dart';
import 'package:riffhouse/services/jellyfin_service.dart';
import 'package:riffhouse/services/playlist_service.dart';
import 'package:riffhouse/services/podcast_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

JellyfinTrack _track(String id) => JellyfinTrack(
      id: id,
      name: id,
      artists: ['A'],
      albumArtist: 'A',
      albumId: 'al',
      albumName: 'Al',
      genres: const ['Rock'],
      durationMs: 1000,
      serverId: 's',
    );

class _ThrowingPlaylists extends JellyfinService {
  _ThrowingPlaylists() : super(serverUrl: 'http://localhost', accessToken: 't');
  @override
  Future<List<JellyfinTrack>> getPlaylistTracks(String playlistId,
          {bool throwOnError = false}) async =>
      throw StateError('server must not be called offline');
}

Playability _offline(Set<String> downloaded) => Playability(
      serverReachable: () => false,
      internetAvailable: () => false,
      isTrackDownloaded: downloaded.contains,
      isEpisodeDownloaded: (_) => false,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late PlaylistService service;
  final library = [for (var i = 0; i < 10; i++) _track('t$i')];
  const downloaded = {'t1', 't4', 't7'};

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    service = PlaylistService(db, _ThrowingPlaylists());
  });
  tearDown(() async => db.close());

  DailyMixSlotConfig music(MusicSourceType type,
          {int count = 5, List<String> playlists = const []}) =>
      DailyMixSlotConfig(
        slotType: DailyMixSlotType.music,
        musicSourceType: type,
        selectedPlaylistIds: playlists,
        fixedCount: count,
      );

  test('offline Daily Drive contains only playable items', () async {
    final p = _offline(downloaded);
    final result = await service.generateCustomDailyMix(
      config: DailyMixConfig(slots: [music(MusicSourceType.frequentlyPlayed)]),
      libraryTracks: library,
      podcastService: PodcastService(),
      canPlay: p.canPlay,
      offline: p.offline,
    );
    expect(result, isNotEmpty);
    expect(result.every(p.canPlay), isTrue);
    expect(result.map((t) => t.id).toSet(), downloaded);
  });

  test('offline playlist slot uses stored track ids and never calls the server',
      () async {
    final p = _offline(downloaded);
    final result = await service.generateCustomDailyMix(
      config: DailyMixConfig(
          slots: [music(MusicSourceType.playlist, playlists: ['pl'])]),
      libraryTracks: library,
      podcastService: PodcastService(),
      canPlay: p.canPlay,
      offline: p.offline,
      offlinePlaylistTrackIds: (id) => id == 'pl' ? ['t1', 't4', 't2'] : [],
    );
    // t2 is stored but not playable, so it is dropped.
    expect(result.map((t) => t.id).toSet(), {'t1', 't4'});
  });

  test('offline generation does not report incomplete', () async {
    final p = _offline(downloaded);
    var incomplete = false;
    await service.generateCustomDailyMix(
      config: DailyMixConfig(slots: [
        music(MusicSourceType.playlist, playlists: ['missing']),
      ]),
      libraryTracks: library,
      podcastService: PodcastService(),
      onIncomplete: () => incomplete = true,
      canPlay: p.canPlay,
      offline: p.offline,
      offlinePlaylistTrackIds: (_) => const [],
    );
    expect(incomplete, isFalse);
  });

  test('cached online smart mix is filtered offline', () async {
    await cacheSmartMix('daily', library);
    final kept = await getPlayableCachedSmartMix(
        'daily', _offline({'t0', 't1', 't2', 't3', 't4', 't5'}));
    expect(kept!.map((t) => t.id), ['t0', 't1', 't2', 't3', 't4', 't5']);

    // Under half survives: caller regenerates from the offline pool.
    expect(await getPlayableCachedSmartMix('daily', _offline({'t0', 't1'})),
        isNull);
    // The cached online mix itself is untouched.
    expect(await getCachedSmartMix('daily'), hasLength(10));
  });
}
