import 'package:cached_network_image/cached_network_image.dart';
import '../offline/app_image_cache.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

import '../models/jellyfin_models.dart';
import '../providers/auth_provider.dart';
import '../providers/library_provider.dart';
import '../providers/offline_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/local_cover.dart';
import '../services/favorites_store.dart';
import 'liked_songs_screen.dart';

class PlaylistsScreen extends ConsumerStatefulWidget {
  const PlaylistsScreen({super.key});

  @override
  ConsumerState<PlaylistsScreen> createState() => _PlaylistsScreenState();
}

class _PlaylistsScreenState extends ConsumerState<PlaylistsScreen> {
  final _searchController = TextEditingController();
  String _filterQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final playlistsAsync = ref.watch(playlistsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Your Playlists'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh Playlists',
            onPressed: () => ref.read(playlistsProvider.notifier).refresh(),
          ),
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _showCreateDialog(context, ref),
          ),
        ],
      ),
      body: playlistsAsync.when(
        loading: () => _buildShimmer(context),
        error: (e, _) => RefreshIndicator(
          onRefresh: () => ref.read(playlistsProvider.notifier).refresh(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              const SizedBox(height: 96),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Error loading playlists: $e',
                        style: const TextStyle(color: AppColors.textMuted)),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Retry'),
                      onPressed: () => ref.read(playlistsProvider.notifier).refresh(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        data: (playlists) {
          if (playlists.isEmpty && FavoritesStore.count == 0) {
            return _emptyState(context, ref);
          }

          final q = _filterQuery.trim().toLowerCase();
          final filtered = q.isEmpty
              ? playlists
              : playlists
                  .where((p) => p.name.toLowerCase().contains(q))
                  .toList();
          // Liked Songs is filtered by name like any other playlist.
          final showLiked = q.isEmpty ||
              FavoritesStore.likedSongsTitle.toLowerCase().contains(q);

          return RefreshIndicator(
            onRefresh: () => ref.read(playlistsProvider.notifier).refresh(),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _filterQuery.isNotEmpty
                            ? AppColors.primary
                            : AppColors.glassBorder,
                        width: _filterQuery.isNotEmpty ? 1.5 : 1,
                      ),
                    ),
                    child: TextField(
                      controller: _searchController,
                      style: const TextStyle(
                          color: AppColors.textPrimary, fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'Filter playlists...',
                        hintStyle: const TextStyle(
                            color: AppColors.textMuted, fontSize: 14),
                        prefixIcon: const Icon(Icons.search_rounded,
                            color: AppColors.primary, size: 22),
                        suffixIcon: _filterQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded,
                                    color: AppColors.textMuted, size: 20),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _filterQuery = '');
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                      ),
                      onChanged: (v) => setState(() => _filterQuery = v),
                    ),
                  ),
                ),
                Expanded(
                  child: filtered.isEmpty && !showLiked
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 64),
                            Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.search_off_rounded,
                                      color: AppColors.textMuted, size: 56),
                                  const SizedBox(height: 12),
                                  Text(
                                    'No playlists matching "$_filterQuery"',
                                    style: const TextStyle(
                                        color: AppColors.textMuted, fontSize: 15),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        )
                      : GridView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: gridColumns(context),
                            childAspectRatio: 0.8,
                            mainAxisSpacing: 16,
                            crossAxisSpacing: 16,
                          ),
                          // Liked Songs sits in front of the server's
                          // playlists.
                          itemCount: filtered.length + (showLiked ? 1 : 0),
                          itemBuilder: (ctx, i) {
                            if (showLiked && i == 0) {
                              return const _LikedSongsCard();
                            }
                            return _PlaylistCard(
                                playlist: filtered[i - (showLiked ? 1 : 0)]);
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateDialog(context, ref),
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('New Playlist',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _buildShimmer(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: gridColumns(context),
        childAspectRatio: 0.8,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
      ),
      itemCount: 6,
      itemBuilder: (_, __) => Shimmer.fromColors(
        baseColor: AppColors.surfaceVariant,
        highlightColor: AppColors.card,
        child: Container(
            decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(16),
        )),
      ),
    );
  }

  Widget _emptyState(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      onRefresh: () => ref.read(playlistsProvider.notifier).refresh(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 80),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.queue_music_outlined,
                    color: AppColors.textMuted, size: 64),
                const SizedBox(height: 16),
                Text('No playlists yet',
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                const Text('Create your first playlist or pull down to refresh',
                    style: TextStyle(color: AppColors.textMuted)),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Refresh Playlists'),
                  onPressed: () => ref.read(playlistsProvider.notifier).refresh(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showCreateDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    String? selectedGenre;
    final genres = ref.read(homeGenreMixesProvider).valueOrNull ?? [];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('New Playlist',
              style: TextStyle(color: AppColors.textPrimary)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: controller,
                  style: const TextStyle(color: AppColors.textPrimary),
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'Playlist name',
                    hintStyle: TextStyle(color: AppColors.textMuted),
                  ),
                ),
                if (genres.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Generate from genre (optional):',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: genres.map((genre) {
                      final isSelected = selectedGenre == genre;
                      return ChoiceChip(
                        label: Text(genre),
                        selected: isSelected,
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.surfaceVariant,
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : AppColors.textPrimary,
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              selectedGenre = genre;
                              if (controller.text.isEmpty || controller.text.endsWith(' Mix')) {
                                controller.text = '$genre Mix';
                              }
                            } else {
                              selectedGenre = null;
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel',
                  style: TextStyle(color: AppColors.textSecondary)),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = controller.text.trim();
                if (name.isNotEmpty) {
                  Navigator.pop(ctx);
                  final playlistService = ref.read(playlistServiceProvider);
                  List<String> trackIds = [];
                  if (selectedGenre != null) {
                    // Offline, only downloads: a mix of the whole library
                    // would pin tracks that cannot play.
                    final tracks =
                        await ref.read(addableTracksProvider.future);
                    final mixTracks = await playlistService.getSmartMix(
                      genreFilter: [selectedGenre!],
                      libraryTracks: tracks,
                    );
                    trackIds = mixTracks.map((t) => t.id).toList();
                  }
                  final newId = await playlistService.createPlaylistOnServer(name, trackIds);
                  if (newId != null) {
                    ref.invalidate(playlistsProvider);
                  }
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Playlist card
// ---------------------------------------------------------------------------

/// Opens the Liked Songs playlist; shows how many songs are in it.
class _LikedSongsCard extends StatelessWidget {
  const _LikedSongsCard();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/liked-songs'),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.glassBorder, width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                child: SizedBox(
                  width: double.infinity,
                  child: LikedSongsArt(iconSize: 48),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    FavoritesStore.likedSongsTitle,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  ValueListenableBuilder<int>(
                    valueListenable: FavoritesStore.revision,
                    builder: (context, _, __) {
                      final count = FavoritesStore.count;
                      return Text(
                        '$count ${count == 1 ? 'track' : 'tracks'}',
                        style: const TextStyle(
                            color: AppColors.textMuted, fontSize: 12),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaylistCard extends ConsumerWidget {
  final JellyfinPlaylist playlist;
  const _PlaylistCard({required this.playlist});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.watch(musicServiceProvider);
    final imageUrl = (service != null && playlist.imageTag != null)
        ? service.getImageUrl(playlist.id, playlist.imageTag!)
        : null;

    return GestureDetector(
      onTap: () => context.push('/playlist/${playlist.id}'),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border:
              Border.all(color: AppColors.glassBorder, width: 0.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(16)),
                child: LocalCoverOr(
                  itemId: playlist.id,
                  child: imageUrl != null
                      ? CachedNetworkImage(
                          imageUrl: imageUrl,
                          cacheManager: AppImageCache.manager,
                          cacheKey: AppImageCache.keyFor(imageUrl),
                          fit: BoxFit.cover,
                          width: double.infinity,
                          errorWidget: (_, __, ___) => _gradientPh(),
                          placeholder: (_, __) => _gradientPh(),
                        )
                      : _gradientPh(),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    playlist.name,
                    style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${playlist.trackCount} tracks',
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _gradientPh() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary.withValues(alpha: 0.4), AppColors.card],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Center(
          child: Icon(Icons.queue_music_rounded,
              color: AppColors.primary, size: 40)),
    );
  }
}
