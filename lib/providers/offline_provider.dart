import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../offline/connectivity_monitor.dart';
import '../models/jellyfin_models.dart';
import '../models/podcast_episode.dart';
import '../offline/offline_search.dart';
import 'library_provider.dart';
import 'podcast_provider.dart';
import '../offline/download_registry.dart';
import '../offline/playability.dart';
import '../offline/podcast_download_store.dart';

class OfflineStatus {
  final bool serverReachable;
  final bool internetAvailable;

  const OfflineStatus({
    this.serverReachable = true,
    this.internetAvailable = true,
  });

  /// The app is offline when the server cannot be reached.
  bool get offline => !serverReachable;
}

class OfflineStatusNotifier extends Notifier<OfflineStatus> {
  @override
  OfflineStatus build() {
    final monitor = ConnectivityMonitor.instance;
    if (monitor == null) return const OfflineStatus();
    OfflineStatus current() => OfflineStatus(
          serverReachable: monitor.serverReachable.value,
          internetAvailable: monitor.internetAvailable.value,
        );
    void update() => state = current();
    monitor.serverReachable.addListener(update);
    monitor.internetAvailable.addListener(update);
    ref.onDispose(() {
      monitor.serverReachable.removeListener(update);
      monitor.internetAvailable.removeListener(update);
    });
    return current();
  }
}

final offlineStatusProvider =
    NotifierProvider<OfflineStatusNotifier, OfflineStatus>(
        OfflineStatusNotifier.new);

/// The download registry, as a provider so tests can substitute it.
final downloadRegistryProvider =
    Provider<DownloadRegistry>((ref) => DownloadRegistry.instance);

/// Bumps whenever the set of downloaded tracks changes. Read lazily so tests
/// can override it without a [DownloadRegistry].
final downloadRegistryRevisionProvider = Provider<int>((ref) {
  final revision = DownloadRegistry.instance.revision;
  void bump() => ref.invalidateSelf();
  revision.addListener(bump);
  ref.onDispose(() => revision.removeListener(bump));
  return revision.value;
});

/// Bumps whenever the set of downloaded podcast episodes changes.
final podcastDownloadRevisionProvider = Provider<int>((ref) {
  final revision = PodcastDownloadStore.instance.revision;
  void bump() => ref.invalidateSelf();
  revision.addListener(bump);
  ref.onDispose(() => revision.removeListener(bump));
  return revision.value;
});

/// Tracks the user downloaded, refreshed when connectivity or the downloaded
/// set changes. Shared by the offline library lists.
final downloadedTracksProvider = FutureProvider<List<JellyfinTrack>>((ref) {
  ref.watch(playabilityProvider);
  return ref.read(downloadRegistryProvider).downloadedTracks();
});

/// Tracks the playlist editors may offer: the whole library online, only
/// downloads offline (nothing else could play, and adding pins it).
final addableTracksProvider = FutureProvider<List<JellyfinTrack>>((ref) {
  if (ref.watch(offlineStatusProvider.select((s) => s.offline))) {
    return ref.watch(downloadedTracksProvider.future);
  }
  return ref.watch(tracksProvider.future);
});

/// A [Playability] that rebuilds its dependants when connectivity or the
/// downloaded set changes.
final playabilityProvider = Provider<Playability>((ref) {
  final status = ref.watch(offlineStatusProvider);
  ref.watch(downloadRegistryRevisionProvider);
  ref.watch(podcastDownloadRevisionProvider);
  return buildPlayability(
    serverReachable: () => status.serverReachable,
    internetAvailable: () => status.internetAvailable,
  );
});

/// Offline search over downloaded content, shared by both search surfaces.
final offlineSearchProvider =
    FutureProvider.autoDispose.family<OfflineSearchResult, String>((ref, query) async {
  final status = ref.watch(offlineStatusProvider);
  ref.watch(podcastDownloadRevisionProvider);
  final tracks = await ref.watch(downloadedTracksProvider.future);
  final playlists = await ref.watch(playlistsProvider.future);
  final episodes = status.internetAvailable
      ? (ref.watch(recentEpisodesProvider).valueOrNull ?? const [])
      : const <PodcastEpisode>[];
  final inputs = buildOfflineSearchInputs(
    downloadedTracks: tracks,
    offlinePlaylists: playlists,
    loadedFeedEpisodes: episodes,
    downloadedEpisodes: PodcastDownloadStore.instance.all,
    internetAvailable: status.internetAvailable,
  );
  return searchOffline(query,
      tracks: inputs.tracks,
      playlists: inputs.playlists,
      episodes: inputs.episodes);
});
