import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../audio/queue_notifier.dart';
import '../models/podcast_episode.dart';
import '../theme/app_theme.dart';

/// Search result row for a podcast episode; tapping plays it.
class EpisodeResultTile extends ConsumerWidget {
  final PodcastEpisode episode;
  const EpisodeResultTile({super.key, required this.episode});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: const Icon(Icons.podcasts_rounded, color: AppColors.textMuted),
      title: Text(episode.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
              color: AppColors.textPrimary, fontWeight: FontWeight.w500)),
      subtitle: Text(episode.podcastTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
      onTap: () => ref.read(queueNotifierProvider.notifier).playTrack(
            episode.toJellyfinTrack(),
            queue: [episode.toJellyfinTrack()],
            queueIndex: 0,
            fromType: 'podcast',
            fromId: episode.podcastFeedId,
            fromTitle: episode.podcastTitle,
          ),
    );
  }
}
