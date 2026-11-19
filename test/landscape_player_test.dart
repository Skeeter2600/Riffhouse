import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riffhouse/audio/queue_notifier.dart';
import 'package:riffhouse/models/jellyfin_models.dart';
import 'package:riffhouse/database/app_database.dart';
import 'package:riffhouse/offline/download_registry.dart';
import 'package:riffhouse/offline/podcast_download_store.dart';
import 'package:riffhouse/providers/download_provider.dart';
import 'package:riffhouse/providers/offline_provider.dart';
import 'package:riffhouse/providers/podcast_download_provider.dart';
import 'package:riffhouse/screens/player_screen.dart';
import 'package:riffhouse/widgets/offline_badge.dart';
import 'package:riffhouse/widgets/player_download_button.dart';
import 'package:riffhouse/services/cache_service.dart';
import 'package:drift/native.dart';

class _FakeDownloads extends DownloadNotifier {
  @override
  DownloadState build() => const DownloadState();
}

class _FakeRegistry implements DownloadRegistry {
  @override
  bool isTrackDownloaded(String id) => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _OfflineNotifier extends OfflineStatusNotifier {
  @override
  OfflineStatus build() => const OfflineStatus(serverReachable: false);
}

class _FakePodcastDownloads extends PodcastDownloadNotifier {}

class _FakeQueue extends StateNotifier<QueueState> implements QueueNotifier {
  _FakeQueue(super.state);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

JellyfinTrack _t(String id) => JellyfinTrack(
      id: id,
      name: 'A fairly long song title to stress the layout',
      artists: const ['Artist'],
      albumArtist: 'Artist',
      albumName: 'Album',
      albumId: 'alb',
      genres: const [],
      durationMs: 200000,
      serverId: id.startsWith('podcast_') ? '' : 's',
    );

Future<void> _pump(WidgetTester tester, JellyfinTrack track, Size size,
    {bool offline = false}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 2.625;
  await tester.pumpWidget(ProviderScope(
    overrides: [
      if (offline) offlineStatusProvider.overrideWith(_OfflineNotifier.new),
      downloadProvider.overrideWith(_FakeDownloads.new),
      downloadRegistryProvider.overrideWithValue(_FakeRegistry()),
      downloadRegistryRevisionProvider.overrideWithValue(0),
      podcastDownloadProvider.overrideWith(_FakePodcastDownloads.new),
      podcastDownloadRevisionProvider.overrideWithValue(0),
      queueNotifierProvider.overrideWith((ref) => _FakeQueue(QueueState(
            tracks: [track],
            isPlaying: true,
            duration: const Duration(minutes: 3),
            position: const Duration(seconds: 30),
          ))),
    ],
    child: const MaterialApp(home: PlayerScreen()),
  ));
  await tester.pump();
}

void main() {
  late AppDatabase db;
  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    PodcastDownloadStore.instance = PodcastDownloadStore(db, CacheService(db));
    DownloadRegistry.instance = _FakeRegistry();
  });
  tearDown(() => db.close());

  void expectUsable(WidgetTester tester, Size physical, Finder f) {
    expect(tester.takeException(), isNull);
    expect(f, findsOneWidget);
    final screen =
        Offset.zero & Size(physical.width / 2.625, physical.height / 2.625);
    expect(screen.contains(tester.getCenter(f)), isTrue);
    expect(f.hitTestable(), findsOneWidget);
  }

  testWidgets('landscape music player: no overflow, controls reachable',
      (tester) async {
    addTearDown(tester.view.reset);
    const size = Size(2400, 1080);
    await _pump(tester, _t('t1'), size, offline: true);
    expectUsable(tester, size, find.byKey(const Key('player-play-pause')));
    expect(find.byType(OfflineBadge), findsOneWidget);
    expect(find.textContaining('Offline'), findsOneWidget);
    expect(find.byType(PlayerDownloadButton), findsOneWidget);
    expect(find.byIcon(Icons.playlist_add_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.queue_music_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Queue'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('landscape podcast player: skip episode hittable',
      (tester) async {
    addTearDown(tester.view.reset);
    const size = Size(2400, 1080);
    await _pump(tester, _t('podcast_g1'), size);
    expectUsable(tester, size, find.byKey(const Key('player-skip-episode')));
    expectUsable(tester, size, find.byKey(const Key('player-play-pause')));
  });

  for (final logical in const [Size(700, 600), Size(640, 360)]) {
    for (final id in ['t1', 'podcast_g1']) {
      testWidgets('window $logical, $id stays usable', (tester) async {
        addTearDown(tester.view.reset);
        final size = logical * 2.625;
        await _pump(tester, _t(id), size);
        expectUsable(tester, size, find.byKey(const Key('player-play-pause')));
        if (id.startsWith('podcast_')) {
          expectUsable(
              tester, size, find.byKey(const Key('player-skip-episode')));
        }
      });
    }
  }

  // Portrait layout also serves windows too narrow for the landscape layout
  // (600x400 dp) and short phones: it must scroll rather than overflow.
  for (final logical in const [Size(600, 400), Size(360, 560)]) {
    testWidgets('short window $logical: portrait player scrolls to controls',
        (tester) async {
      addTearDown(tester.view.reset);
      final size = logical * 2.625;
      await _pump(tester, _t('podcast_g1'), size);
      final play = find.byKey(const Key('player-play-pause'));
      await tester.ensureVisible(play);
      await tester.pump();
      expectUsable(tester, size, play);
      final skip = find.byKey(const Key('player-skip-episode'));
      await tester.ensureVisible(skip);
      await tester.pump();
      expectUsable(tester, size, skip);
    });
  }

  testWidgets('normal portrait phone: art keeps full width minus 64',
      (tester) async {
    addTearDown(tester.view.reset);
    const size = Size(1080, 2400);
    await _pump(tester, _t('t1'), size);
    final art = find.byType(AspectRatio).first;
    expect(tester.getSize(art).width, closeTo(1080 / 2.625 - 64, 0.01));
  });

  testWidgets('portrait player still renders without overflow', (tester) async {
    addTearDown(tester.view.reset);
    const size = Size(1080, 2400);
    await _pump(tester, _t('t1'), size);
    expectUsable(tester, size, find.byKey(const Key('player-play-pause')));
  });
}
