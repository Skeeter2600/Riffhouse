import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';

import '../screens/album_detail_screen.dart';
import '../screens/artist_detail_screen.dart';
import '../screens/library_screen.dart';
import '../screens/liked_songs_screen.dart';
import '../screens/login_screen.dart';
import '../screens/player_screen.dart';
import '../screens/playlist_detail_screen.dart';
import '../screens/playlist_add_tracks_screen.dart';
import '../screens/playlist_smart_add_screen.dart';
import '../screens/playlists_screen.dart';
import '../screens/podcasts_screen.dart';
import '../screens/podcast_detail_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/smart_mix_detail_screen.dart';
import '../screens/daily_mix_config_screen.dart';
import '../screens/downloads_screen.dart';
import '../providers/library_provider.dart';
import '../providers/offline_provider.dart';
import '../providers/update_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/mini_player.dart';
import '../widgets/offline_badge.dart';
import '../widgets/update_dialog.dart';

// ---------------------------------------------------------------------------
// Shell scaffold
// ---------------------------------------------------------------------------

class _ShellScaffold extends ConsumerStatefulWidget {
  final StatefulNavigationShell navigationShell;

  const _ShellScaffold({required this.navigationShell});

  @override
  ConsumerState<_ShellScaffold> createState() => _ShellScaffoldState();
}

class _ShellScaffoldState extends ConsumerState<_ShellScaffold> {
  @override
  Widget build(BuildContext context) {
    // Keep Android Auto synced with background library data updates
    ref.watch(androidAutoSyncProvider);

    // The library providers load themselves when first watched (and again
    // whenever the sign-in changes), so nothing is refreshed by hand here:
    // doing so re-downloaded the whole library on every launch.

    // Watching the update provider here starts the launch-time update check;
    // each new prompt (update found, or notes after updating) opens a dialog.
    ref.listen<int>(updateProvider.select((s) => s.promptSeq), (previous, next) {
      final prompt = ref.read(updateProvider).prompt;
      if (prompt != null && mounted) showUpdateDialog(context, prompt);
    });

    final currentIndex = widget.navigationShell.currentIndex;
    final offline =
        ref.watch(offlineStatusProvider.select((s) => s.offline));


    return PopScope(
      canPop: currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (currentIndex != 0) {
          widget.navigationShell.goBranch(0);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        // Offline: the badge gets its own strip under the status bar and the
        // tabs lay out below it, so it never covers a centred title.
        // The tree shape stays fixed either way so toggling never remounts
        // the tab navigators (which would lose each tab's stack).
        body: Column(
          children: [
            if (offline)
              const SafeArea(
                bottom: false,
                child: Padding(
                  padding: EdgeInsets.only(top: 4, bottom: 2),
                  child: Center(child: OfflineBadge()),
                ),
              ),
            Expanded(
              // The Builder's context has the keyboard already taken off by this
              // Scaffold; with the outer one the tab would make room for it
              // again and hide its content while typing.
              child: Builder(
                builder: (context) => MediaQuery.removePadding(
                  context: context,
                  removeTop: offline,
                  child: widget.navigationShell,
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MiniPlayer(),
            NavigationBar(
              selectedIndex: widget.navigationShell.currentIndex,
              onDestinationSelected: (index) {
                widget.navigationShell.goBranch(
                  index,
                  initialLocation: index == widget.navigationShell.currentIndex,
                );
              },
              backgroundColor: AppColors.surface,
              surfaceTintColor: Colors.transparent,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.library_music_outlined),
                  selectedIcon: Icon(Icons.library_music),
                  label: 'Library',
                ),
                NavigationDestination(
                  icon: Icon(Icons.queue_music_outlined),
                  selectedIcon: Icon(Icons.queue_music),
                  label: 'Playlists',
                ),
                NavigationDestination(
                  icon: Icon(Icons.podcasts_outlined),
                  selectedIcon: Icon(Icons.podcasts),
                  label: 'Podcasts',
                ),
                NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings),
                  label: 'Settings',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Provider & Router Definition
// ---------------------------------------------------------------------------

/// Exposes the persistent [GoRouter] instance.
///
/// We watch [authProvider] so that GoRouter is re-initialized (triggering
/// the redirect callback) when the authentication state changes.
final routerProvider = Provider<GoRouter>((ref) {
  final user = ref.watch(authProvider);
  final isLoggedIn = user != null;

  return GoRouter(
    initialLocation: '/home/library',
    redirect: (context, state) {
      final isGoingToLogin = state.matchedLocation == '/login';

      if (!isLoggedIn && !isGoingToLogin) return '/login';
      if (isLoggedIn && isGoingToLogin) return '/home/library';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            _ShellScaffold(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home/library',
                builder: (context, state) => const LibraryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home/playlists',
                builder: (context, state) => const PlaylistsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home/podcasts',
                builder: (context, state) => const PodcastsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/home/search',
        redirect: (context, state) => '/home/library',
      ),
      GoRoute(
        path: '/liked-songs',
        builder: (context, state) => const LikedSongsScreen(),
      ),
      GoRoute(
        path: '/home/downloads',
        builder: (context, state) => const DownloadsScreen(),
      ),
      GoRoute(
        path: '/downloads',
        builder: (context, state) => const DownloadsScreen(),
      ),
      GoRoute(
        path: '/player',
        builder: (context, state) => const PlayerScreen(),
      ),
      GoRoute(
        path: '/album/:albumId',
        builder: (context, state) => AlbumDetailScreen(
          albumId: state.pathParameters['albumId']!,
        ),
      ),
      GoRoute(
        path: '/podcast/:feedId',
        builder: (context, state) => PodcastDetailScreen(
          feedId: state.pathParameters['feedId']!,
        ),
      ),
      GoRoute(
        path: '/artist/:artistId',
        builder: (context, state) => ArtistDetailScreen(
          artistId: state.pathParameters['artistId']!,
        ),
      ),
      GoRoute(
        path: '/playlist/:playlistId',
        builder: (context, state) => PlaylistDetailScreen(
          playlistId: state.pathParameters['playlistId']!,
        ),
      ),
      GoRoute(
        path: '/playlist/:playlistId/add',
        builder: (context, state) => PlaylistAddTracksScreen(
          playlistId: state.pathParameters['playlistId']!,
        ),
      ),
      GoRoute(
        path: '/playlist/:playlistId/smart-add',
        builder: (context, state) => PlaylistSmartAddScreen(
          playlistId: state.pathParameters['playlistId']!,
        ),
      ),
      GoRoute(
        path: '/smart-mix/:mixType',
        builder: (context, state) => SmartMixDetailScreen(
          mixType: state.pathParameters['mixType']!,
        ),
      ),
      GoRoute(
        path: '/daily-mix-config',
        builder: (context, state) => const DailyMixConfigScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
});
