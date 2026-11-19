import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riffhouse/models/jellyfin_models.dart';
import 'package:riffhouse/offline/download_registry.dart';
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

  testWidgets('downloaded track shows done icon and removes on tap',
      (tester) async {
    final fake = await _pump(tester, downloadedIds: {'t1'});
    expect(find.byIcon(Icons.download_done_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.download_done_rounded));
    await tester.pump();
    expect(fake.removed, ['t1']);
    expect(fake.downloaded, isEmpty);
  });

  testWidgets('downloading track shows progress', (tester) async {
    await _pump(tester,
        state: const DownloadState(
            activeDownloadingIds: {'t1'}, progressMap: {'t1': 0.5}));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
