import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/jellyfin_models.dart';
import '../models/podcast_episode.dart';
import '../offline/podcast_download_store.dart';
import '../providers/download_provider.dart';
import '../providers/offline_provider.dart';
import '../theme/app_theme.dart';
import 'episode_download_button.dart';

const _downloadedColor = Color(0xFF10B981);
const _podcastPrefix = 'podcast_';

/// Download control for the player screen: downloads the current song, or the
/// current podcast episode, and shows idle / progress / downloaded.
class PlayerDownloadButton extends ConsumerWidget {
  final JellyfinTrack? track;

  const PlayerDownloadButton({super.key, required this.track});

  /// The episode a podcast track stands for: the stored one if downloaded,
  /// else rebuilt from the track fields.
  static PodcastEpisode episodeFor(JellyfinTrack track) {
    final guid = track.id.substring(_podcastPrefix.length);
    for (final e in PodcastDownloadStore.instance.all) {
      if (e.guid == guid) return e;
    }
    final feedId = track.albumId.startsWith(_podcastPrefix)
        ? track.albumId.substring(_podcastPrefix.length)
        : track.albumId;
    return PodcastEpisode(
      guid: guid,
      title: track.name,
      description: '',
      streamUrl: track.remoteStreamUrl ?? '',
      pubDate: track.dateCreated ?? DateTime.now(),
      imageUrl: track.imageTag ?? '',
      duration: Duration(milliseconds: track.durationMs),
      podcastFeedId: feedId,
      podcastTitle: track.albumArtist,
      podcastPublisher: track.albumName,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = track;
    if (t == null) {
      return const IconButton(
        icon: Icon(Icons.download_outlined, color: AppColors.textSecondary),
        onPressed: null,
      );
    }
    if (t.id.startsWith(_podcastPrefix)) {
      return EpisodeDownloadButton(episode: episodeFor(t), confirmRemove: true);
    }

    ref.watch(downloadRegistryRevisionProvider);
    final downloads = ref.watch(downloadProvider);
    final notifier = ref.read(downloadProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);

    if (downloads.activeDownloadingIds.contains(t.id) ||
        downloads.queuedIds.contains(t.id)) {
      final progress = downloads.progressMap[t.id];
      return IconButton(
        tooltip: 'Cancel download',
        onPressed: () => notifier.removeDownloadedTrack(t.id),
        icon: SizedBox(
          width: 24,
          height: 24,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: progress == null || progress == 0 ? null : progress,
                strokeWidth: 2.5,
                color: AppColors.primary,
                backgroundColor: AppColors.surfaceVariant,
              ),
              const Icon(Icons.close_rounded,
                  size: 14, color: AppColors.textSecondary),
            ],
          ),
        ),
      );
    }

    if (ref.read(downloadRegistryProvider).isTrackDownloaded(t.id)) {
      return IconButton(
        tooltip: 'Remove download',
        icon: const Icon(Icons.download_done_rounded, color: _downloadedColor),
        onPressed: () async {
          if (!await confirmRemoveDownload(context)) return;
          await notifier.removeDownloadedTrack(t.id);
          messenger.showSnackBar(
            SnackBar(content: Text('Removed "${t.name}" from downloads')),
          );
        },
      );
    }

    return IconButton(
      tooltip: 'Download',
      icon: const Icon(Icons.download_outlined, color: AppColors.textSecondary),
      onPressed: () async {
        messenger.showSnackBar(
          SnackBar(
            content: Text('Downloading "${t.name}"...'),
            backgroundColor: AppColors.primary,
          ),
        );
        final ok = await notifier.downloadSingleTrack(t);
        final message = ref.read(downloadProvider).message;
        if (!ok && message != null) {
          messenger.showSnackBar(SnackBar(content: Text(message)));
        }
      },
    );
  }
}
