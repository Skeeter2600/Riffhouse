import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riffhouse/database/app_database.dart';
import 'package:riffhouse/models/daily_mix_config.dart';
import 'package:riffhouse/models/jellyfin_models.dart';
import 'package:riffhouse/models/podcast_episode.dart';
import 'package:riffhouse/models/podcast_feed.dart';
import 'package:riffhouse/providers/auth_provider.dart';
import 'package:riffhouse/providers/offline_provider.dart';
import 'package:riffhouse/providers/podcast_provider.dart';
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

DailyMixSlotConfig _podcastSlot() => DailyMixSlotConfig(
      slotType: DailyMixSlotType.podcast,
      podcastSelectionType: PodcastSelectionType.anySubscribed,
      podcastCount: 1,
    );

const _feed = PodcastFeed(
  id: 'f1',
  title: 'F',
  publisher: 'P',
  rssUrl: 'http://x',
  imageUrl: '',
  description: '',
  category: 'Tech',
);

class _FakePodcasts extends PodcastService {
  final bool throwsOnFeeds;
  _FakePodcasts({this.throwsOnFeeds = false});
  @override
  Future<List<PodcastFeed>> getSubscribedFeeds() async =>
      throwsOnFeeds ? throw StateError('no feeds') : [_feed];
  @override
  Future<Set<String>> getListenedEpisodes() async => {};
  @override
  Future<List<PodcastEpisode>> fetchEpisodes(PodcastFeed feed,
          {bool forceRefresh = false}) async =>
      [
        PodcastEpisode(
          guid: 'g1',
          title: 'Ep',
          description: '',
          streamUrl: 'http://x/ep.mp3',
          pubDate: DateTime(2026),
          imageUrl: '',
          duration: const Duration(minutes: 5),
          podcastFeedId: 'f1',
          podcastTitle: 'F',
          podcastPublisher: 'P',
        ),
      ];
}

class _FakeTracks extends TracksNotifier {
  @override
  Future<List<JellyfinTrack>> build() async =>
      [for (var i = 0; i < 10; i++) _track('t$i')];
}

/// A smart mix that only finishes once [gate] opens, over all of its input.
class _SlowMixes extends PlaylistService {
  final Future<void> gate;
  _SlowMixes(super.db, super.music, this.gate);
  @override
  Future<List<JellyfinTrack>> getSmartMix({
    List<String>? genreFilter,
    String? artistFilter,
    int count = 30,
    required List<JellyfinTrack> libraryTracks,
  }) async {
    await gate;
    return libraryTracks;
  }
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
    // A podcast slot whose subscription lookup fails reports incomplete online
    // but must not offline.
    Future<bool> run(Playability p) async {
      var incomplete = false;
      await service.generateCustomDailyMix(
        config: DailyMixConfig(slots: [_podcastSlot()]),
        libraryTracks: library,
        podcastService: _FakePodcasts(throwsOnFeeds: true),
        onIncomplete: () => incomplete = true,
        canPlay: p.canPlay,
        offline: p.offline,
      );
      return incomplete;
    }

    final online = Playability(
      serverReachable: () => true,
      internetAvailable: () => true,
      isTrackDownloaded: (_) => false,
      isEpisodeDownloaded: (_) => false,
    );
    expect(await run(online), isTrue);
    expect(await run(_offline(downloaded)), isFalse);
  });

  test('podcast slot follows internet, not the server', () async {
    Future<List<String>> run({required bool internet}) async {
      final p = Playability(
        serverReachable: () => false,
        internetAvailable: () => internet,
        isTrackDownloaded: (_) => false,
        isEpisodeDownloaded: (_) => false,
      );
      final r = await service.generateCustomDailyMix(
        config: DailyMixConfig(slots: [_podcastSlot()]),
        libraryTracks: library,
        podcastService: _FakePodcasts(),
        canPlay: p.canPlay,
        offline: p.offline,
      );
      return r.map((t) => t.id).toList();
    }

    expect(await run(internet: true), ['podcast_g1']);
    expect(await run(internet: false), isEmpty);
  });

  test('a mix generated online is reduced to playable once offline', () async {
    final gate = Completer<void>();
    final offline = StateProvider<bool>((_) => false);
    final container = ProviderContainer(overrides: [
      tracksProvider.overrideWith(_FakeTracks.new),
      playlistServiceProvider
          .overrideWithValue(_SlowMixes(db, _ThrowingPlaylists(), gate.future)),
      podcastServiceProvider.overrideWithValue(PodcastService()),
      playabilityProvider.overrideWith((ref) => ref.watch(offline)
          ? _offline(downloaded)
          : Playability(
              serverReachable: () => true,
              internetAvailable: () => true,
              isTrackDownloaded: (_) => false,
              isEpisodeDownloaded: (_) => false,
            )),
    ]);
    addTearDown(container.dispose);
    final sub = container.listen(smartMixTracksProvider('daily'), (_, __) {});
    addTearDown(sub.close);

    await Future<void>.delayed(Duration.zero);
    container.read(offline.notifier).state = true; // server drops mid-generation
    await Future<void>.delayed(Duration.zero);
    gate.complete();

    final result = await container.read(smartMixTracksProvider('daily').future);
    expect(result, isNotEmpty);
    expect(result.map((t) => t.id).toSet().difference(downloaded), isEmpty);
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
