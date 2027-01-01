import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riffhouse/models/jellyfin_models.dart';
import 'package:riffhouse/database/app_database.dart';
import 'package:riffhouse/models/podcast_episode.dart';
import 'package:riffhouse/offline/download_registry.dart';
import 'package:riffhouse/offline/podcast_download_store.dart';
import 'package:riffhouse/providers/podcast_download_provider.dart';
import 'package:riffhouse/services/cache_service.dart';
import 'package:riffhouse/providers/download_provider.dart';
import 'package:riffhouse/providers/offline_provider.dart';
import 'package:riffhouse/widgets/player_download_button.dart';

class _FakeDownloads extends DownloadNotifier {
  final DownloadState initial;
  final List<String> downloaded = [];
  final List<String> removed = [];
  _FakeDownloads([this.initial = const DownloadState()]);

  @override
  DownloadState build() => initial;

  @override
  Future<bool> downloadSingleTrack(JellyfinTrack track) async {
    downloaded.add(track.id);
    return true;
  }

  @override
  Future<void> removeDownloadedTrack(String trackId) async {
    removed.add(trackId);
  }
}

class _FakeRegistry implements DownloadRegistry {
  final Set<String> downloadedIds;
  _FakeRegistry([this.downloadedIds = const {}]);

  @override
  bool isTrackDownloaded(String id) => downloadedIds.contains(id);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _track = JellyfinTrack(
  id: 't1',
  name: 'Song',
  artists: ['Artist'],
  albumArtist: 'Artist',
  albumName: 'Album',
  albumId: 'alb',
  genres: [],
  durationMs: 1000,
  serverId: 's',
);

const _podcastTrack = JellyfinTrack(
  id: 'podcast_g1',
  name: 'Episode',
  artists: ['Feed'],
  albumArtist: 'Feed',
  albumName: 'Pub',
  albumId: 'podcast_f1',
  genres: [],
  durationMs: 1000,
  serverId: '',
  remoteStreamUrl: 'http://x/g1.mp3',
);

class _FakePodcastDownloads extends PodcastDownloadNotifier {
  final List<String> deleted = [];

  @override
  Future<void> delete(String guid) async => deleted.add(guid);
}

/// A store that reports every episode as downloaded.
class _DownloadedStore extends PodcastDownloadStore {
  _DownloadedStore(super.db, super.cache);

  @override
  bool isDownloaded(String guid) => true;
}

Future<_FakeDownloads> _pump(WidgetTester tester,
    {DownloadState state = const DownloadState(),
    Set<String> downloadedIds = const {}}) async {
  final fake = _FakeDownloads(state);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      downloadProvider.overrideWith(() => fake),
      downloadRegistryProvider
          .overrideWithValue(_FakeRegistry(downloadedIds)),
      downloadRegistryRevisionProvider.overrideWithValue(0),
    ],
    child: const MaterialApp(
      home: Scaffold(body: PlayerDownloadButton(track: _track)),
    ),
  ));
  return fake;
}

void main() {
  testWidgets('tapping downloads the current music track', (tester) async {
    final fake = await _pump(tester);
    await tester.tap(find.byIcon(Icons.download_outlined));
    await tester.pump();
    expect(fake.downloaded, ['t1']);
  });

  testWidgets('tapping a downloaded track asks before removing',
      (tester) async {
    final fake = await _pump(tester, downloadedIds: {'t1'});
    expect(find.byIcon(Icons.download_done_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.download_done_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Remove download?'), findsOneWidget);
    expect(fake.removed, isEmpty);
  });

  testWidgets('Cancel keeps the download', (tester) async {
    final fake = await _pump(tester, downloadedIds: {'t1'});
    await tester.tap(find.byIcon(Icons.download_done_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Remove download?'), findsNothing);
    expect(fake.removed, isEmpty);
  });

  testWidgets('Remove calls removeDownloadedTrack', (tester) async {
    final fake = await _pump(tester, downloadedIds: {'t1'});
    await tester.tap(find.byIcon(Icons.download_done_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(fake.removed, ['t1']);
    expect(fake.downloaded, isEmpty);
  });

  group('podcast track', () {
    late AppDatabase db;
    late _FakePodcastDownloads podcast;

    setUp(() {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      PodcastDownloadStore.instance = _DownloadedStore(db, CacheService(db));
      podcast = _FakePodcastDownloads();
    });
    tearDown(() => db.close());

    Future<void> pumpPodcast(WidgetTester tester) => tester.pumpWidget(
          ProviderScope(
            overrides: [
              podcastDownloadProvider.overrideWith(() => podcast),
              podcastDownloadRevisionProvider.overrideWithValue(0),
            ],
            child: const MaterialApp(
              home: Scaffold(
                  body: PlayerDownloadButton(track: _podcastTrack)),
            ),
          ),
        );

    testWidgets('confirms before removing a downloaded episode',
        (tester) async {
      await pumpPodcast(tester);
      await tester.tap(find.byIcon(Icons.download_done_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Remove download?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(podcast.deleted, isEmpty);

      await tester.tap(find.byIcon(Icons.download_done_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(podcast.deleted, ['g1']);
    });
  });

  testWidgets('downloading track shows progress', (tester) async {
    await _pump(tester,
        state: const DownloadState(
            activeDownloadingIds: {'t1'}, progressMap: {'t1': 0.5}));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
