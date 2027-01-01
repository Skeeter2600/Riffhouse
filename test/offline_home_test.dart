import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riffhouse/models/jellyfin_models.dart';
import 'package:riffhouse/offline/download_registry.dart';
import 'package:riffhouse/providers/auth_provider.dart';
import 'package:riffhouse/providers/library_provider.dart';
import 'package:riffhouse/providers/offline_provider.dart';
import 'package:riffhouse/providers/podcast_provider.dart';
import 'package:riffhouse/screens/library_screen.dart';

RecentlyPlayedItem item(String id, RecentlyPlayedType type) =>
    RecentlyPlayedItem(
        id: id,
        title: id,
        subtitle: '',
        type: type,
        lastPlayedAt: DateTime(2026));

class _Offline extends OfflineStatusNotifier {
  @override
  OfflineStatus build() =>
      const OfflineStatus(serverReachable: false, internetAvailable: false);
}

class _Registry extends Fake implements DownloadRegistry {
  @override
  List<String> playlistTrackIds(String playlistId) => const [];
}

void main() {
  test('filterRecentlyPlayedOffline keeps only items with a playable track',
      () {
    final items = [
      item('a', RecentlyPlayedType.album),
      item('b', RecentlyPlayedType.album),
      item('c', RecentlyPlayedType.artist),
      item('d', RecentlyPlayedType.mix),
    ];
    final kept = filterRecentlyPlayedOffline(items,
        hasPlayable: (i) => i.id == 'a' || i.id == 'd');
    expect(kept.map((i) => i.id), ['a', 'd']);
    expect(
        filterRecentlyPlayedOffline(items, hasPlayable: (_) => false), isEmpty);
  });

  testWidgets('offline library screen hides server-only rows', (tester) async {
    final album = JellyfinAlbum(
        id: 'x', name: 'X', artist: 'Y', trackCount: 1, genres: const []);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        offlineStatusProvider.overrideWith(() => _Offline()),
        musicServiceProvider.overrideWithValue(null),
        downloadRegistryProvider.overrideWithValue(_Registry()),
        downloadedTracksProvider.overrideWith((ref) async => []),
        podcastDownloadRevisionProvider.overrideWith((ref) => 0),
        recentEpisodesProvider.overrideWith((ref) async => []),
        newAlbumsProvider.overrideWith((ref) async =>
            NewForYouData(albums: [album], isFallback: false)),
      ],
      child: const MaterialApp(home: LibraryScreen()),
    ));
    await tester.pump();
    await tester.pump();
    expect(find.text('Smart Mixes'), findsOneWidget);
    expect(find.text('New For You'), findsNothing);
    expect(find.text('Albums'), findsNothing);
    expect(find.text('News & Podcasts'), findsNothing);
  });
}
