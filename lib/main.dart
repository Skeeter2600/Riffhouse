import 'dart:async';
import 'offline/podcast_download_store.dart';
import 'package:audio_service/audio_service.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'offline/playability.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'audio/audio_handler.dart';
import 'audio/queue_notifier.dart';
import 'database/app_database.dart';
import 'offline/connectivity_monitor.dart';
import 'offline/download_registry.dart';
import 'offline/pending_change_sync.dart';
import 'providers/auth_provider.dart';
import 'providers/database_provider.dart';
import 'router/app_router.dart';
import 'services/cache_service.dart';
import 'services/favorites_store.dart';
import 'services/jellyfin_service.dart';
import 'services/offline_cache_interceptor.dart';
import 'services/play_reporter.dart';
import 'services/playlist_service.dart';
import 'theme/app_theme.dart';
import 'utils/app_paths.dart';
import 'services/local_cover_store.dart';

late final JellyfinAudioHandler globalAudioHandler;
late final PlaylistService globalPlaylistService;
late final CacheService globalCacheService;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Desktop installs used to keep their data in the Documents folder.
  await migrateLegacyDesktopData();

  await LocalCoverStore.init();

  // 1. Open the Drift database.
  final db = AppDatabase();

  // 2. Bootstrap minimal services needed by the audio handler at startup.
  globalCacheService = CacheService(db);
  await globalCacheService.init();
  DownloadRegistry.instance = DownloadRegistry(db, globalCacheService);
  await DownloadRegistry.instance.load();
  PodcastDownloadStore.instance =
      PodcastDownloadStore(db, globalCacheService);
  await PodcastDownloadStore.instance.load();
  
  // Restore the saved sign-in up front, so the audio handler (which Android
  // Auto can start without the UI) and the first frame both have it.
  await AuthNotifier.loadDeviceId();
  try {
    JellyfinService.appVersion = (await PackageInfo.fromPlatform()).version;
  } catch (_) {
    // Keep the default
  }
  final savedSession = await db.getServerConfig();
  final initialService = savedSession == null
      ? MusicService.signedOut()
      : MusicService.create(
          type: ServerType.fromId(savedSession.serverType),
          serverUrl: savedSession.serverUrl,
          accessToken: savedSession.accessToken,
          userId: savedSession.userId,
        );
  globalPlaylistService = PlaylistService(db, initialService);
  await FavoritesStore.load(initialService);

  // Track whether the server and the internet can be reached. The signed-out
  // stub points at localhost, so it counts as reachable.
  final connectivity = Connectivity();
  bool hasInternet(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);
  final monitor = ConnectivityMonitor(
    probeServer: () async {
      final service = globalPlaylistService.musicService;
      return !service.isSignedIn || await service.isReachable();
    },
    checkInternet: () async =>
        hasInternet(await connectivity.checkConnectivity()),
    internetChanges: connectivity.onConnectivityChanged.map(hasInternet),
  );
  ConnectivityMonitor.instance = monitor;
  // Waits at most ConnectivityMonitor.startupProbeBound (3 s); a server that
  // has not answered by then starts offline, so the first screen and Android
  // Auto are already filtered, and comes back on its first success.
  await monitor.start();
  // Timers do not run while the phone sleeps. Lives as long as the app.
  AppLifecycleListener(onResume: monitor.retryNow);

  Playability.instance = buildPlayability(
    serverReachable: () =>
        ConnectivityMonitor.instance?.serverReachable.value ?? true,
    internetAvailable: () =>
        ConnectivityMonitor.instance?.internetAvailable.value ?? true,
  );

  // Likes and playlist edits made offline are queued and sent each time the
  // server comes back.
  FavoritesStore.pendingDb = db;
  FavoritesStore.isOffline = () => Playability.instance.offline;
  var wasReachable = monitor.serverReachable.value;
  monitor.serverReachable.addListener(() {
    final reachable = monitor.serverReachable.value;
    if (reachable && !wasReachable) {
      // Stop serving cached answers, then send what waited offline: queued
      // edits first, then plays, then refresh likes (which waits for queued
      // likes to go out).
      OfflineCacheInterceptor.resetReachability();
      final service = globalPlaylistService.musicService;
      unawaited(() async {
        try {
          await PendingChangeSync.flush(service, db);
          await PlayReporter.flush(service);
          await FavoritesStore.sync(service);
        } catch (_) {
          // Best effort; the next reconnect or app start tries again.
        }
      }());
    }
    wasReachable = reachable;
  });

  // 3. Register the audio handler with AudioService.
  globalAudioHandler = await AudioService.init(
    builder: () => JellyfinAudioHandler(
      cacheService: globalCacheService,
      playlistService: globalPlaylistService,
    ),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.riffhouse.audio',
      androidNotificationChannelName: 'Riffhouse',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
      androidNotificationIcon: 'drawable/ic_notification',
    ),
  );

  // 4. Launch the app with provider overrides.
  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        savedSessionProvider.overrideWithValue(savedSession),
        audioHandlerProvider.overrideWithValue(globalAudioHandler),
      ],
      child: const RiffhouseApp(),
    ),
  );
}

// ---------------------------------------------------------------------------
// Root app widget
// ---------------------------------------------------------------------------

class RiffhouseApp extends ConsumerWidget {
  const RiffhouseApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'Riffhouse',
      theme: AppTheme.dark,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
