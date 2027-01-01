import 'package:cached_network_image/cached_network_image.dart';
import '../offline/app_image_cache.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../audio/queue_notifier.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import 'art_placeholder.dart';

class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queueState = ref.watch(queueNotifierProvider);
    final track = queueState.currentTrack;

    if (track == null) return const SizedBox.shrink();

    final progress = (queueState.duration != null &&
            queueState.duration!.inMilliseconds > 0)
        ? (queueState.position.inMilliseconds /
                queueState.duration!.inMilliseconds)
            .clamp(0.0, 1.0)
        : 0.0;

    // Built from the track like the full player does. The mediaItem's artUri
    // turns into a content:// file link (for Android Auto) that
    // CachedNetworkImage cannot load, which left the art blank.
    final service = ref.watch(musicServiceProvider);
    final String? artUrl;
    if (track.id.startsWith('podcast_')) {
      artUrl = track.imageTag;
    } else if (service != null &&
        track.imageTag != null &&
        track.imageTag!.isNotEmpty) {
      artUrl = service.getImageUrl(track.id, track.imageTag!);
    } else if (service != null && track.albumId.isNotEmpty) {
      artUrl = service.getAlbumArtUrl(track.albumId);
    } else {
      artUrl = null;
    }

    return GestureDetector(
      onTap: () => context.push('/player'),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.card,
          border: Border(
            top: BorderSide(color: AppColors.glassBorder, width: 0.5),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Progress bar at the very top
            LinearProgressIndicator(
              value: progress,
              backgroundColor: AppColors.surfaceVariant,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppColors.primary),
              minHeight: 2,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  // Album art
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: 42,
                      height: 42,
                      child: _buildArt(artUrl),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Track info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          track.name,
                          style: Theme.of(context)
                              .textTheme
                              .bodyLarge
                              ?.copyWith(fontWeight: FontWeight.w600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          track.artists.join(', '),
                          style: Theme.of(context).textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  // Play / Pause button
                  IconButton(
                    icon: Icon(
                      queueState.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: AppColors.textPrimary,
                      size: 28,
                    ),
                    onPressed: () {
                      final notifier =
                          ref.read(queueNotifierProvider.notifier);
                      queueState.isPlaying
                          ? notifier.pause()
                          : notifier.play();
                    },
                  ),
                  // Skip next
                   IconButton(
                    icon: Icon(
                      (queueState.currentTrack?.id.startsWith('podcast_') ?? false)
                          ? Icons.fast_forward_rounded
                          : Icons.skip_next_rounded,
                      color: AppColors.textSecondary,
                      size: 24,
                    ),
                    onPressed: () =>
                        ref.read(queueNotifierProvider.notifier).skipToNext(),
                  ),
                  // Open full player
                  IconButton(
                    icon: const Icon(
                      Icons.keyboard_arrow_up_rounded,
                      color: AppColors.textSecondary,
                      size: 26,
                    ),
                    onPressed: () => context.push('/player'),
                    tooltip: 'Open player',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildArt(String? url) {
    if (url != null && url.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: url,
        cacheManager: AppImageCache.manager,
        cacheKey: AppImageCache.keyFor(url),
        fit: BoxFit.cover,
        placeholder: (_, __) => const ArtPlaceholder(size: 20),
        errorWidget: (_, __, ___) => const ArtPlaceholder(size: 20),
      );
    }
    return const ArtPlaceholder(size: 20);
  }
}
