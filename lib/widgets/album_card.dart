import 'package:cached_network_image/cached_network_image.dart';
import '../offline/app_image_cache.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/jellyfin_models.dart';
import '../providers/auth_provider.dart';
import 'art_placeholder.dart';

// ---------------------------------------------------------------------------
// AlbumCard widget
// ---------------------------------------------------------------------------

class AlbumCard extends ConsumerWidget {
  final JellyfinAlbum album;
  const AlbumCard({super.key, required this.album});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.watch(musicServiceProvider);
    final imageUrl = (service != null && album.imageTag != null)
        ? service.getImageUrl(album.id, album.imageTag!)
        : null;

    return GestureDetector(
      onTap: () => context.push('/album/${album.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: imageUrl != null
                  ? CachedNetworkImage(
                      imageUrl: imageUrl,
                      cacheManager: AppImageCache.manager,
                      cacheKey: AppImageCache.keyFor(imageUrl),
                      fit: BoxFit.cover,
                      width: double.infinity,
                      placeholder: (_, __) => const ArtPlaceholder(icon: Icons.album, size: 40),
                      errorWidget: (_, __, ___) => const ArtPlaceholder(icon: Icons.album, size: 40),
                    )
                  : const ArtPlaceholder(icon: Icons.album, size: 40),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            album.name,
            style: Theme.of(context).textTheme.labelLarge,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            album.artist,
            style: Theme.of(context).textTheme.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
