import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/podcast_episode.dart';
import '../offline/podcast_download_store.dart';
import '../providers/offline_provider.dart';
import '../providers/podcast_download_provider.dart';
import '../theme/app_theme.dart';

const _downloadedColor = Color(0xFF10B981);

/// Asks before a download is removed. True when the user chose Remove.
Future<bool> confirmRemoveDownload(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Remove download?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Remove'),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Download control for a podcast episode, in the style of the album download
/// button: idle, progress (tap to cancel), downloaded (tap to remove).
class EpisodeDownloadButton extends ConsumerWidget {
  final PodcastEpisode episode;

  /// Ask for confirmation before removing a finished download.
  final bool confirmRemove;

  const EpisodeDownloadButton({
    super.key,
    required this.episode,
    this.confirmRemove = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(podcastDownloadRevisionProvider);
    final downloads = ref.watch(podcastDownloadProvider);
    final notifier = ref.read(podcastDownloadProvider.notifier);
    final guid = episode.guid;

    Widget button({
      required String tooltip,
      required Widget icon,
      required VoidCallback onPressed,
    }) =>
        IconButton(
          tooltip: tooltip,
          icon: icon,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          onPressed: onPressed,
        );

    if (downloads.downloading.contains(guid)) {
      return button(
        tooltip: 'Cancel download',
        onPressed: () => notifier.cancel(guid),
        icon: SizedBox(
          width: 20,
          height: 20,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: downloads.progress[guid] == 0
                    ? null
                    : downloads.progress[guid],
                strokeWidth: 2.5,
                color: AppColors.primary,
                backgroundColor: AppColors.surfaceVariant,
              ),
              const Icon(Icons.close_rounded,
                  size: 12, color: AppColors.textSecondary),
            ],
          ),
        ),
      );
    }

    if (PodcastDownloadStore.instance.isDownloaded(guid)) {
      return button(
        tooltip: 'Remove download',
        icon: const Icon(Icons.download_done_rounded,
            color: _downloadedColor, size: 20),
        onPressed: () async {
          if (confirmRemove && !await confirmRemoveDownload(context)) return;
          await notifier.delete(guid);
        },
      );
    }

    return button(
      tooltip: 'Download episode',
      icon: const Icon(Icons.download_rounded,
          color: AppColors.primary, size: 20),
      onPressed: () async {
        final messenger = ScaffoldMessenger.of(context);
        await notifier.download(episode);
        final message = ref.read(podcastDownloadProvider).message;
        if (message != null) {
          messenger.showSnackBar(SnackBar(content: Text(message)));
        }
      },
    );
  }
}
