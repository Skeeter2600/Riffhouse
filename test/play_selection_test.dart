// ignore_for_file: depend_on_referenced_packages
import 'dart:async';
import 'dart:convert';

import 'package:audio_service/audio_service.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';
import 'package:riffhouse/audio/audio_handler.dart';
import 'package:riffhouse/database/app_database.dart';
import 'package:riffhouse/models/jellyfin_models.dart';
import 'package:riffhouse/offline/download_registry.dart';
import 'package:riffhouse/offline/playability.dart';
import 'package:riffhouse/offline/podcast_download_store.dart';
import 'package:riffhouse/services/cache_service.dart';
import 'package:riffhouse/services/jellyfin_service.dart';
import 'package:riffhouse/services/playlist_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _songLength = Duration(seconds: 24);

/// How long a (Bluetooth) output takes from "play" to sound.
const _startLatency = Duration(milliseconds: 300);
/// How long the server takes to deliver a song.
var _loadTime = const Duration(milliseconds: 80);

/// Stands in for the phone's player: keeps time like one, and can say which
/// song is sounding and where in it.
class _FakePlayer extends AudioPlayerPlatform {
  _FakePlayer(super.id);

  final _events = StreamController<PlaybackEventMessage>.broadcast();
  final _data = StreamController<PlayerDataMessage>.broadcast();
  List<String> songs = [];
  int index = 0;
  bool playing = false;
  bool disposed = false;
  double volume = 1;
  ProcessingStateMessage state = ProcessingStateMessage.idle;
  Duration _base = Duration.zero;
  DateTime _since = DateTime.now();
  Timer? _end;
  Completer<void>? _playDone;
  int _loads = 0;

  bool get _running => playing && state == ProcessingStateMessage.ready;

  Duration get position {
    if (!_running) return _base;
    final ran = DateTime.now().difference(_since);
    return _base + (ran.isNegative ? Duration.zero : ran);
  }

  /// `song@position` while this player can be heard, otherwise null.
  ({String song, Duration at, double volume})? get audible =>
      !disposed && _running && volume > 0.02 && !DateTime.now().isBefore(_since)
          ? (song: songs[index], at: position, volume: volume)
          : null;

  @override
  Stream<PlaybackEventMessage> get playbackEventMessageStream => _events.stream;
  @override
  Stream<PlayerDataMessage> get playerDataMessageStream => _data.stream;

  void _emit() {
    if (disposed) return;
    _events.add(PlaybackEventMessage(
      processingState: state,
      updateTime: DateTime.now().isBefore(_since) ? _since : DateTime.now(),
      updatePosition: position,
      bufferedPosition: _songLength,
      duration: state == ProcessingStateMessage.loading ? null : _songLength,
      icyMetadata: null,
      currentIndex: index,
      androidAudioSessionId: null,
    ));
  }

  void _run(Duration from, {Duration latency = Duration.zero}) {
    _base = from;
    _since = DateTime.now().add(latency);
    _end?.cancel();
    if (_running) _end = Timer(_songLength - from + latency, _songEnded);
  }

  void _songEnded() {
    if (index + 1 < songs.length) {
      index++;
      _run(Duration.zero);
    } else {
      _base = _songLength;
      state = ProcessingStateMessage.completed;
      _playDone?.complete();
      _playDone = null;
    }
    _emit();
  }

  static List<String> _flatten(AudioSourceMessage m) => switch (m) {
        ConcatenatingAudioSourceMessage() =>
          m.children.expand(_flatten).toList(),
        UriAudioSourceMessage() => [Uri.parse(m.uri).pathSegments[1]],
        _ => throw UnimplementedError(),
      };

  @override
  Future<LoadResponse> load(LoadRequest request) async {
    final load = ++_loads;
    _end?.cancel();
    songs = _flatten(request.audioSourceMessage);
    index = request.initialIndex ?? 0;
    _base = request.initialPosition ?? Duration.zero;
    state = ProcessingStateMessage.loading;
    _emit();
    await Future<void>.delayed(_loadTime);
    if (load != _loads) throw PlatformException(code: 'abort');
    state = ProcessingStateMessage.ready;
    _run(_base, latency: playing ? _startLatency : Duration.zero);
    _emit();
    return LoadResponse(duration: _songLength);
  }

  @override
  Future<PlayResponse> play(PlayRequest request) async {
    if (playing) return PlayResponse();
    final from = position;
    playing = true;
    _run(from, latency: _startLatency);
    _emit();
    final done = _playDone = Completer<void>();
    await done.future;
    return PlayResponse();
  }

  @override
  Future<PauseResponse> pause(PauseRequest request) async {
    if (!playing) return PauseResponse();
    _base = position;
    playing = false;
    _end?.cancel();
    _playDone?.complete();
    _playDone = null;
    _emit();
    return PauseResponse();
  }

  @override
  Future<SeekResponse> seek(SeekRequest request) async {
    index = request.index ?? index;
    state = ProcessingStateMessage.ready;
    _run(request.position ?? Duration.zero);
    _emit();
    return SeekResponse();
  }

  @override
  Future<SetVolumeResponse> setVolume(SetVolumeRequest request) async {
    volume = request.volume;
    return SetVolumeResponse();
  }

  @override
  Future<SetSpeedResponse> setSpeed(SetSpeedRequest r) async =>
      SetSpeedResponse();
  @override
  Future<SetPitchResponse> setPitch(SetPitchRequest r) async =>
      SetPitchResponse();
  @override
  Future<SetSkipSilenceResponse> setSkipSilence(
          SetSkipSilenceRequest r) async =>
      SetSkipSilenceResponse();
  @override
  Future<SetLoopModeResponse> setLoopMode(SetLoopModeRequest r) async =>
      SetLoopModeResponse();
  @override
  Future<SetShuffleModeResponse> setShuffleMode(
          SetShuffleModeRequest r) async =>
      SetShuffleModeResponse();
  @override
  Future<SetShuffleOrderResponse> setShuffleOrder(
          SetShuffleOrderRequest r) async =>
      SetShuffleOrderResponse();
  @override
  Future<SetAndroidAudioAttributesResponse> setAndroidAudioAttributes(
          SetAndroidAudioAttributesRequest r) async =>
      SetAndroidAudioAttributesResponse();
  @override
  Future<ConcatenatingInsertAllResponse> concatenatingInsertAll(
      ConcatenatingInsertAllRequest r) async {
    songs.insertAll(r.index, r.children.expand(_flatten));
    if (r.index <= index) index += r.children.length;
    _emit();
    return ConcatenatingInsertAllResponse();
  }

  @override
  Future<ConcatenatingRemoveRangeResponse> concatenatingRemoveRange(
      ConcatenatingRemoveRangeRequest r) async {
    songs.removeRange(r.startIndex, r.endIndex);
    if (r.endIndex <= index) index -= r.endIndex - r.startIndex;
    _emit();
    return ConcatenatingRemoveRangeResponse();
  }
}

class _FakePlatform extends JustAudioPlatform {
  final players = <String, _FakePlayer>{};

  @override
  Future<AudioPlayerPlatform> init(InitRequest request) async {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    return players[request.id] = _FakePlayer(request.id);
  }

  @override
  Future<DisposePlayerResponse> disposePlayer(
      DisposePlayerRequest request) async {
    players.remove(request.id)
      ?..disposed = true
      .._end?.cancel();
    return DisposePlayerResponse();
  }

  Iterable<({String song, Duration at, double volume})> get audible =>
      players.values.map((p) => p.audible).nonNulls;
}

List<JellyfinTrack> _songs(String prefix, int count) => [
      for (var i = 0; i < count; i++)
        JellyfinTrack(
          id: '$prefix$i',
          name: '$prefix$i',
          artists: const ['x'],
          albumArtist: 'x',
          albumId: '',
          albumName: prefix,
          genres: const [],
          durationMs: _songLength.inMilliseconds,
          serverId: 's',
        ),
    ];

/// Takes [lookupTime] to find songs to continue with, like a slow server.
class _SlowRecommendations extends PlaylistService {
  _SlowRecommendations(AppDatabase db) : super(db, MusicService.signedOut());

  Duration lookupTime = Duration.zero;
  bool findsNothing = false;

  @override
  Future<List<JellyfinTrack>> getRecommendedTracksForPlaylist({
    required List<JellyfinTrack> playlistTracks,
    required List<JellyfinTrack> libraryTracks,
    Set<String> excludedTrackIds = const {},
    int count = 5,
  }) async {
    final after = playlistTracks.last.albumName;
    final nothing = findsNothing;
    await Future<void>.delayed(lookupTime);
    if (nothing) return [];
    return _songs('like-$after-', 2);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final databases = <AppDatabase>[];
  late _FakePlatform platform;
  late _SlowRecommendations recommendations;
  late CacheService cache;

  Future<JellyfinAudioHandler> start(
      {bool savedQueue = false,
      int savedAtMs = 7000,
      bool counted = false}) async {
    _loadTime = const Duration(milliseconds: 80);
    SharedPreferences.setMockInitialValues({
      'playback_gapless_enabled': false,
      if (savedQueue) 'playback_position_ms': savedAtMs,
      if (savedQueue) 'playback_counted': counted,
      if (savedQueue)
        'playback_queue_tracks': jsonEncode([
          for (final t in _songs('old', 3)) {'id': t.id, 'name': t.name, 'durationMs': t.durationMs},
        ]),
    });
    platform = _FakePlatform();
    JustAudioPlatform.instance = platform;
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    databases.add(db);
    if (savedQueue) {
      await db.saveServerConfig(ServerConfigsCompanion.insert(
          serverUrl: 'http://s', userId: 'u', username: 'u', accessToken: 't'));
    }
    cache = CacheService(db);
    DownloadRegistry.instance = DownloadRegistry(db, cache);
    PodcastDownloadStore.instance = PodcastDownloadStore(db, cache);
    Playability.instance = buildPlayability(
        serverReachable: () => true, internetAvailable: () => true);
    return JellyfinAudioHandler(
      cacheService: cache,
      playlistService: recommendations = _SlowRecommendations(db),
    );
  }

  setUp(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
        const MethodChannel('com.ryanheise.audio_session'), (_) async => null);
    messenger.setMockMethodCallHandler(
        const MethodChannel('com.ryanheise.android_audio_manager'),
        (call) async => call.method == 'requestAudioFocus' ? true : null);
    messenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => '.');
  });

  tearDown(() async {
    for (final p in platform.players.values.toList()) {
      p._end?.cancel();
      p.disposed = true;
    }
  });

  // The handler cannot be disposed and still writes after a test ends.
  tearDownAll(() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    for (final db in databases) {
      await db.close();
    }
  });

  Future<void> wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));
  List<String> heard() => platform.audible.map((s) => s.song).toList();

  test('switching album while one is playing', () async {
    final handler = await start();
    await wait(200);
    unawaited(handler.playQueue(_songs('a', 12), 3));
    await wait(600);
    expect(heard(), ['a3']);
    final shown = <String?>[];
    final sub = handler.mediaItem.skip(1).listen((m) => shown.add(m?.id));
    addTearDown(sub.cancel);
    unawaited(handler.playQueue(_songs('b', 4), 0));
    await wait(600);
    expect(heard(), ['b0']);
    expect(shown.toSet(), {'b0'}, reason: 'position 3 was the old album');
    expect(cache.queuedIds, {'b0', 'b1', 'b2', 'b3'});
  });

  test('switching album while the first is still loading', () async {
    final handler = await start();
    await wait(200);
    _loadTime = const Duration(seconds: 3);
    unawaited(handler.playQueue(_songs('a', 3), 0).catchError((_) {}));
    await wait(300);
    _loadTime = const Duration(milliseconds: 80);
    unawaited(handler.playQueue(_songs('b', 3), 0));
    await wait(1000);
    expect(heard(), ['b0'], reason: 'must not wait for the abandoned album');
    await wait(3000);
    expect(heard(), ['b0']);
  });

  for (final gap in [0, 90, 99, 100, 101, 105, 150, 300]) {
    test('an album picked $gap ms into a 100 ms look-up of what plays next '
        'is not replaced by it', () async {
      final handler = await start();
      await wait(100);
      recommendations.findsNothing = true;
      unawaited(handler.playQueue(_songs('a', 1), 0));
      await wait(500);
      recommendations.findsNothing = false;
      recommendations.lookupTime = const Duration(milliseconds: 100);
      unawaited(handler.skipToNext());
      await wait(gap);
      unawaited(handler.playQueue(_songs('b', 3), 0).catchError((_) {}));
      await wait(900);
      expect(heard(), ['b0']);
      expect(handler.mediaItem.value?.id, 'b0');
      expect(handler.queue.value.map((m) => m.id), ['b0', 'b1', 'b2']);
    });
  }

  for (final (name, songs, at, repeat) in [
    ('mid playlist', 30, 4, AudioServiceRepeatMode.none),
    ('first song', 30, 0, AudioServiceRepeatMode.none),
    ('repeating', 30, 4, AudioServiceRepeatMode.all),
    ('long playlist', 800, 4, AudioServiceRepeatMode.none),
  ]) {
    test('turning on shuffle while playing shuffles what follows: $name',
        () async {
      final handler = await start();
      await wait(100);
      final order = _songs('a', songs);
      unawaited(handler.playQueue(order, at));
      await wait(600);
      await handler.setRepeatMode(repeat);
      await handler.setShuffleMode(AudioServiceShuffleMode.all);
      expect(heard(), ['a$at'], reason: 'the song keeps playing');
      final ids = handler.currentQueue.map((t) => t.id).toList();
      expect(ids.toSet().length, songs);
      expect(ids, isNot(order.map((t) => t.id).toList()));
      expect(platform.players.values.first.songs, ids);
      await handler.skipToNext();
      await wait(400);
      expect(heard(), [ids[at + 1]]);
      expect(handler.mediaItem.value?.id, ids[at + 1]);
    });
  }

  test('Shuffle on the page of the playing playlist starts it shuffled',
      () async {
    final handler = await start();
    await wait(100);
    final order = _songs('a', 30);
    unawaited(handler.playQueue(order, 4));
    await wait(600);
    unawaited(handler.playQueue(order, 0, shuffle: true));
    await wait(700);
    final ids = handler.currentQueue.map((t) => t.id).toList();
    expect(ids, isNot(order.map((t) => t.id).toList()));
    expect(platform.players.values.first.songs, ids);
    expect(heard(), [ids.first]);
    expect(handler.playbackState.value.shuffleMode,
        AudioServiceShuffleMode.all);
  });

  test('the saved queue is back, paused, after launch', () async {
    final handler = await start(savedQueue: true);
    await wait(800);
    expect(handler.queue.value.map((m) => m.id), ['old0', 'old1', 'old2']);
    expect(handler.mediaItem.value?.id, 'old0');
    expect(heard(), isEmpty);
    const saved = Duration(seconds: 7);
    expect(platform.players.values.first.position, saved);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('playback_position_ms'), saved.inMilliseconds,
        reason: 'reopening the app twice must not lose it either');
  });

  // Songs here last 24 seconds, so they count as played after 12.
  Future<List<(String, bool)>> played() async => [
        for (final p in await databases.last.getAllPlays())
          (p.jellyfinId, p.skipped),
      ];

  test('a skip before the mark is no play, one after it is a skipped play',
      () async {
    final handler = await start();
    await wait(200);
    unawaited(handler.playQueue(_songs('a', 5), 0));
    await wait(700);
    await handler.seek(const Duration(seconds: 13));
    await wait(700);
    await handler.skipToNext(); // a0: counted, then skipped
    await wait(700);
    await handler.skipToNext(); // a1: skipped early
    await wait(700);
    await handler.seek(const Duration(seconds: 13)); // a2: counted
    await wait(700);
    expect(await played(), [('a0', true), ('a2', false)]);
    final db = databases.last;
    expect((await db.getPlaybackRecord('a0'))!.skipCount, 0);
    expect((await db.getPlaybackRecord('a1'))!.skipCount, 1);
    expect((await db.getPlaybackRecord('a1'))!.playCount, 0);
  });

  test('reopening the app does not count a counted song again',
      () async {
    // The saved position is a little behind: just short of the mark.
    final handler =
        await start(savedQueue: true, savedAtMs: 11700, counted: true);
    await wait(800);
    unawaited(handler.play());
    await wait(1300);
    expect(heard(), ['old0']);
    expect(await played(), isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('playback_counted'), isTrue,
        reason: 'nor when reopening it twice');
  });

  test('a song that had not counted does after reopening the app', () async {
    final handler = await start(savedQueue: true, savedAtMs: 11700);
    await wait(800);
    unawaited(handler.play());
    await wait(1300);
    expect(await played(), [('old0', false)]);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('playback_counted'), isTrue);
  });

  test('a newly picked song is not credited with the old one\'s position',
      () async {
    final handler = await start();
    await wait(200);
    unawaited(handler.playQueue(_songs('a', 3), 0));
    await wait(600);
    await handler.seek(const Duration(seconds: 13));
    await wait(500);
    _loadTime = const Duration(seconds: 1);
    unawaited(handler.playQueue(_songs('b', 3), 0));
    await wait(1800);
    expect(heard(), ['b0']);
    expect(await played(), [('a0', false)]);
  });

  test('a new queue looks up its own next songs', () async {
    final handler = await start();
    await wait(100);
    recommendations.lookupTime = const Duration(milliseconds: 600);
    unawaited(handler.playQueue(_songs('a', 1), 0));
    await wait(300);
    unawaited(handler.playQueue(_songs('b', 1), 0));
    await wait(1500);
    expect(handler.queue.value.map((m) => m.id),
        ['b0', 'like-b-0', 'like-b-1']);
  });

  for (final gap in [0, 5, 10, 18, 20, 22, 25, 30, 40, 60]) {
    test('a second pick $gap ms after the first, and later ones, play',
        () async {
      final handler = await start();
      await wait(100);
      unawaited(handler.playQueue(_songs('a', 3), 0).catchError((_) {}));
      await wait(gap);
      unawaited(handler.playQueue(_songs('b', 3), 0).catchError((_) {}));
      await wait(700);
      expect(heard(), ['b0']);
      unawaited(handler.playQueue(_songs('c', 3), 0).catchError((_) {}));
      await wait(700);
      expect(heard(), ['c0']);
    });
  }

  for (final delay in [0, 1, 2, 5, 10, 20, 30, 50, 80, 120, 200]) {
    test('an album picked $delay ms after launch beats the saved queue',
        () async {
      final handler = await start(savedQueue: true);
      await wait(delay);
      unawaited(handler.playQueue(_songs('b', 3), 0).catchError((_) {}));
      await wait(1500);
      expect(heard(), ['b0']);
      expect(handler.mediaItem.value?.id, 'b0');
      expect(platform.audible.single.at, lessThan(const Duration(seconds: 2)));
    });
  }
}
