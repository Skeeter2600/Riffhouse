import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riffhouse/models/jellyfin_models.dart';
import 'package:riffhouse/offline/playability.dart';
import 'package:riffhouse/providers/offline_provider.dart';
import 'package:riffhouse/widgets/offline_badge.dart';

JellyfinTrack track(String id) => JellyfinTrack(
      id: id,
      name: id,
      artists: const [],
      albumArtist: '',
      albumId: '',
      albumName: '',
      genres: const [],
      durationMs: 1000,
      serverId: '',
    );

Playability make({
  bool server = true,
  bool internet = true,
  Set<String> tracks = const {},
  Set<String> episodes = const {},
}) =>
    Playability(
      serverReachable: () => server,
      internetAvailable: () => internet,
      isTrackDownloaded: tracks.contains,
      isEpisodeDownloaded: episodes.contains,
    );

class _FixedStatus extends OfflineStatusNotifier {
  final OfflineStatus fixed;
  _FixedStatus(this.fixed);
  @override
  OfflineStatus build() => fixed;
}

void main() {
  test('online: every music track can play', () {
    final p = make();
    expect(p.canPlay(track('a')), isTrue);
    expect(p.offline, isFalse);
  });

  test('offline: only downloaded music can play', () {
    final p = make(server: false, tracks: {'a'});
    expect(p.canPlay(track('a')), isTrue);
    expect(p.canPlay(track('b')), isFalse);
    expect(p.filter([track('a'), track('b')]).map((t) => t.id), ['a']);
    expect(p.offline, isTrue);
  });

  test('podcast streams with internet even when server is down', () {
    final p = make(server: false, internet: true);
    expect(p.canPlay(track('podcast_g1')), isTrue);
  });

  test('podcast without internet needs a download', () {
    expect(make(internet: false).canPlay(track('podcast_g1')), isFalse);
    expect(make(internet: false, episodes: {'g1'}).canPlay(track('podcast_g1')),
        isTrue);
  });

  testWidgets('badge hidden online, shown offline', (tester) async {
    Future<void> pump(OfflineStatus s) => tester.pumpWidget(ProviderScope(
          key: UniqueKey(),
          overrides: [
            offlineStatusProvider.overrideWith(() => _FixedStatus(s)),
          ],
          child: const MaterialApp(home: Scaffold(body: OfflineBadge())),
        ));
    await pump(const OfflineStatus());
    expect(find.textContaining('Offline'), findsNothing);
    await pump(const OfflineStatus(serverReachable: false));
    expect(find.textContaining('Offline'), findsOneWidget);
  });

  test('playabilityProvider follows status and rebuilds on revision change',
      () {
    var revision = 0;
    final status = _Mutable(const OfflineStatus());
    final c = ProviderContainer(overrides: [
      offlineStatusProvider.overrideWith(() => status),
      downloadRegistryRevisionProvider.overrideWith((ref) => revision),
    ]);
    addTearDown(c.dispose);
    // A podcast track is used offline so the lookup never needs a registry.
    final online = c.read(playabilityProvider);
    expect(online.canPlay(track('a')), isTrue);

    status.set(
        const OfflineStatus(serverReachable: false, internetAvailable: false));
    final off = c.read(playabilityProvider);
    expect(identical(off, online), isFalse);
    expect(off.canPlay(track('podcast_g')), isFalse);
    expect(off.offline, isTrue);

    revision = 1;
    c.invalidate(downloadRegistryRevisionProvider);
    expect(identical(c.read(playabilityProvider), off), isFalse);
  });
}

class _Mutable extends OfflineStatusNotifier {
  final OfflineStatus initial;
  _Mutable(this.initial);
  @override
  OfflineStatus build() => initial;
  void set(OfflineStatus s) => state = s;
}
