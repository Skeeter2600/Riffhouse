import 'package:cached_network_image/cached_network_image.dart';
import '../offline/app_image_cache.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/jellyfin_models.dart';
import '../providers/auth_provider.dart';
import '../providers/download_provider.dart';
import '../providers/library_provider.dart';
import '../providers/offline_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/art_placeholder.dart';

class PlaylistAddTracksScreen extends ConsumerStatefulWidget {
  final String playlistId;
  const PlaylistAddTracksScreen({super.key, required this.playlistId});

  @override
  ConsumerState<PlaylistAddTracksScreen> createState() =>
      _PlaylistAddTracksScreenState();
}

class _PlaylistAddTracksScreenState
    extends ConsumerState<PlaylistAddTracksScreen> {
  final _controller = TextEditingController();
  String _query = '';
  // Track IDs added this session so button updates immediately
  final Set<String> _justAdded = {};

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Offline only downloads are offered, and recommendations (which need
    // the whole library and stream previews) are hidden.
    final allTracksAsync = ref.watch(addableTracksProvider);
    final offline =
        ref.watch(offlineStatusProvider.select((s) => s.offline));
    final playlistTracksAsync =
        ref.watch(playlistTracksProvider(widget.playlistId));
    final service = ref.watch(musicServiceProvider);

    final isLoading = allTracksAsync.isLoading;
    final allTracks = allTracksAsync.valueOrNull ?? [];
    final playlistTracks = playlistTracksAsync.valueOrNull ?? [];
    final playlistTrackIds =
        {...playlistTracks.map((t) => t.id), ..._justAdded};

    final q = _query.toLowerCase().trim();
    final filtered = q.isEmpty
        ? <JellyfinTrack>[]
        : allTracks
            .where((t) =>
                t.name.toLowerCase().contains(q) ||
                t.artists.any((a) => a.toLowerCase().contains(q)) ||
                t.albumName.toLowerCase().contains(q))
            .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        leading: const BackButton(color: AppColors.textPrimary),
        title: TextField(
          controller: _controller,
          autofocus: false,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(
            hintText: 'Search tracks to add...',
            hintStyle: TextStyle(color: AppColors.textMuted, fontSize: 14),
            border: InputBorder.none,
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        actions: [
          if (_query.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear, color: AppColors.textMuted),
              onPressed: () {
                _controller.clear();
                setState(() => _query = '');
              },
            ),
        ],
      ),
      body: q.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!offline) ...[
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primary.withValues(alpha: 0.25),
                            AppColors.accent.withValues(alpha: 0.15),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.4),
                          width: 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.auto_awesome_rounded,
                              color: AppColors.primaryLight, size: 40),
                          const SizedBox(height: 12),
                          const Text(
                            'Smart Add Recommendations',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Discover similar tracks tuned to your playlist taste. Swipe to accept or pass.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: () => context.push(
                                '/playlist/${widget.playlistId}/smart-add'),
                            icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                            label: const Text('Open Smart Add'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 36),
                    ],
                    if (isLoading) ...[
                      const SizedBox(
                        width: 32,
                        height: 32,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: AppColors.primary),
                      ),
                      const SizedBox(height: 12),
                      const Text('Loading your library...',
                          style: TextStyle(
                              color: AppColors.textMuted, fontSize: 14)),
                    ] else ...[
                      const Icon(Icons.search_rounded,
                          color: AppColors.textMuted, size: 36),
                      const SizedBox(height: 8),
                      Text(
                        'Search ${allTracks.length} tracks above to add manually',
                        style: const TextStyle(
                            color: AppColors.textMuted, fontSize: 13),
                      ),
                    ],
                  ],
                ),
              ),
            )
          : isLoading
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: AppColors.primary),
                      SizedBox(height: 16),
                      Text('Loading library...',
                          style: TextStyle(color: AppColors.textMuted)),
                    ],
                  ),
                )
          : filtered.isEmpty
              ? const Center(
                  child: Text('No tracks found',
                      style: TextStyle(
                          color: AppColors.textMuted, fontSize: 15)),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final track = filtered[index];
                    final isAdded = playlistTrackIds.contains(track.id);
                    final imageUrl =
                        (service != null && track.imageTag != null)
                            ? service.getImageUrl(track.id, track.imageTag!)
                            : null;

                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 2),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: imageUrl != null
                              ? CachedNetworkImage(
                                  imageUrl: imageUrl,
                                  cacheManager: AppImageCache.manager,
                                  cacheKey: AppImageCache.keyFor(imageUrl),
                                  fit: BoxFit.cover,
                                  errorWidget: (_, __, ___) => const ArtPlaceholder(size: 20),
                                  placeholder: (_, __) => const ArtPlaceholder(size: 20),
                                )
                              : const ArtPlaceholder(size: 20),
                        ),
                      ),
                      title: Text(
                        track.name,
                        style: TextStyle(
                          color: isAdded
                              ? AppColors.textMuted
                              : AppColors.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        track.artists.join(', '),
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 12),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: isAdded
                          ? const Icon(Icons.check_circle_rounded,
                              color: Colors.green, size: 24)
                          : IconButton(
                              icon: const Icon(
                                  Icons.add_circle_outline_rounded,
                                  color: AppColors.primary,
                                  size: 28),
                              onPressed: () async {
                                final playlistService =
                                    ref.read(playlistServiceProvider);
                                final success =
                                    await playlistService.addTrackToPlaylist(
                                  widget.playlistId,
                                  track.id,
                                );
                                if (!context.mounted) return;
                                if (success) {
                                  setState(() => _justAdded.add(track.id));
                                  ref.invalidate(playlistTracksProvider(
                                      widget.playlistId));
                                  ref.invalidate(playlistsProvider);
                                  ref
                                      .read(downloadProvider.notifier)
                                      .onTrackAddedToPlaylist(widget.playlistId, track);
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Failed to add track'),
                                      backgroundColor: Colors.redAccent,
                                    ),
                                  );
                                }
                              },
                            ),
                    );
                  },
                ),
      bottomNavigationBar: offline ? null : SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () => context.push('/playlist/${widget.playlistId}/smart-add'),
              icon: const Icon(Icons.auto_awesome_rounded, color: AppColors.primaryLight, size: 20),
              label: const Text(
                'Open Smart Add (Recommendations)',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.surfaceVariant,
                foregroundColor: AppColors.textPrimary,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: AppColors.primary.withValues(alpha: 0.4)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
