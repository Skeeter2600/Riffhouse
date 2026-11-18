import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../offline/connectivity_monitor.dart';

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
