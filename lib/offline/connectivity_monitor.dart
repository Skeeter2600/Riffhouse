import 'dart:async';

import 'package:flutter/foundation.dart';

/// Watches whether the music server and the internet can be reached.
///
/// The app is "offline" when the server is unreachable. A server that is
/// reachable is only marked unreachable after two failed probes in a row, so
/// one dropped request does not flip the whole app; one success brings it back.
class ConnectivityMonitor {
  /// The monitor created by `main()`; null before it exists (and in tests).
  static ConnectivityMonitor? instance;

  /// The longest [start] waits for its first answers. A server that has not
  /// answered by then counts as unreachable until a probe succeeds, so the
  /// first screen (and Android Auto) is already filtered to downloads.
  static const startupProbeBound = Duration(seconds: 3);

  final Future<bool> Function() _probeServer;
  final Future<bool> Function() _checkInternet;
  final Stream<bool> _internetChanges;
  final Duration onlineInterval;
  final Duration offlineInterval;
  final Duration confirmDelay;

  final ValueNotifier<bool> serverReachable = ValueNotifier(true);
  final ValueNotifier<bool> internetAvailable = ValueNotifier(true);

  Timer? _timer;
  StreamSubscription<bool>? _subscription;
  bool _probing = false;
  bool _probeAgain = false;
  int _failedRetries = 0;
  bool _disposed = false;

  ConnectivityMonitor({
    required Future<bool> Function() probeServer,
    required Future<bool> Function() checkInternet,
    required Stream<bool> internetChanges,
    this.onlineInterval = const Duration(seconds: 60),
    this.offlineInterval = const Duration(seconds: 15),
    this.confirmDelay = const Duration(seconds: 3),
  })  : _probeServer = probeServer,
        _checkInternet = checkInternet,
        _internetChanges = internetChanges;

  /// Probes once (setting the state directly from that single result), then
  /// starts the periodic probes and listens for internet changes. Waits at
  /// most [startupProbeBound]: a probe still running then counts as
  /// unreachable, and its late success brings the server back.
  Future<void> start() async {
    bool? internetResult;
    bool? probeResult;
    final internet = _checkInternet().then<void>(
        (v) => internetResult = v,
        onError: (_) {}); // keep the optimistic default
    final probe = _safeProbe().then((v) => probeResult = v);
    _probing = true;
    await Future.wait([internet, probe])
        .timeout(startupProbeBound, onTimeout: () => const []);
    _probing = false;
    if (_disposed) return;

    final available = internetResult;
    if (available != null) {
      internetAvailable.value = available;
    } else {
      unawaited(internet.then((_) {
        final late = internetResult;
        if (late != null && !_disposed) internetAvailable.value = late;
      }));
    }

    final ok = probeResult;
    serverReachable.value = ok ?? false;
    if (ok == null) {
      // Still running: one success brings the server back.
      unawaited(probe.then((value) {
        if (value && !_disposed) serverReachable.value = true;
      }));
    }
    _subscription = _internetChanges.listen((available) {
      internetAvailable.value = available;
      retryNow();
    });
    _schedule();
  }

  Future<bool> _safeProbe() async {
    try {
      return await _probeServer();
    } catch (_) {
      return false;
    }
  }

  void _schedule() {
    _timer?.cancel();
    if (_disposed) return;
    _timer = Timer(
      serverReachable.value ? onlineInterval : _offlineDelay(),
      () {
        if (!serverReachable.value) _failedRetries++;
        probeNow();
      },
    );
  }

  /// 2, 4 and 8 s after going offline (a VPN or Wi-Fi is often just slow to
  /// connect), then every [offlineInterval].
  Duration _offlineDelay() => _failedRetries < 3
      ? Duration(seconds: 2 << _failedRetries)
      : offlineInterval;

  /// Probes because something changed: the network, or the app was reopened.
  /// A probe already running may still fail from before that, so if it does,
  /// another follows.
  void retryNow() {
    _failedRetries = 0;
    if (_probing) {
      _probeAgain = true;
    } else {
      unawaited(probeNow());
    }
  }

  /// Called when the server answered a request.
  void reportServerAnswer() {
    if (!serverReachable.value) unawaited(probeNow());
  }

  /// Probes the server now. Does nothing if a probe is already running.
  Future<void> probeNow() async {
    if (_probing || _disposed) return;
    _probing = true;
    try {
      var ok = await _safeProbe();
      if (!ok && serverReachable.value) {
        // Only go offline after a second failure.
        await Future<void>.delayed(confirmDelay);
        if (_disposed) return;
        ok = await _safeProbe();
      }
      if (_disposed) return;
      serverReachable.value = ok;
      if (ok) _failedRetries = 0;
    } finally {
      _probing = false;
    }
    final again = _probeAgain && !serverReachable.value;
    _probeAgain = false;
    if (again) return probeNow();
    _schedule();
  }

  /// Called when a request failed in a way that suggests the server is down.
  void reportRequestFailure() => unawaited(probeNow());

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _subscription?.cancel();
    serverReachable.dispose();
    internetAvailable.dispose();
  }
}
