import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../offline/connectivity_monitor.dart';
import '../offline/download_registry.dart';
import '../offline/playability.dart';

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

/// Bumps whenever the set of downloaded tracks changes. Read lazily so tests
/// can override it without a [DownloadRegistry].
final downloadRegistryRevisionProvider = Provider<int>((ref) {
  final revision = DownloadRegistry.instance.revision;
  void bump() => ref.invalidateSelf();
  revision.addListener(bump);
  ref.onDispose(() => revision.removeListener(bump));
  return revision.value;
});

/// A [Playability] that rebuilds its dependants when connectivity or the
/// downloaded set changes.
final playabilityProvider = Provider<Playability>((ref) {
  final status = ref.watch(offlineStatusProvider);
  ref.watch(downloadRegistryRevisionProvider);
  return Playability(
    serverReachable: () => status.serverReachable,
    internetAvailable: () => status.internetAvailable,
    isTrackDownloaded: (id) => DownloadRegistry.instance.isTrackDownloaded(id),
    // Task 9 swaps in PodcastDownloadStore.instance.isDownloaded.
    isEpisodeDownloaded: (_) => false,
  );
});
