import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:audio_service/audio_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../offline/app_image_cache.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../audio/queue_notifier.dart';
import '../audio/queue_order.dart';
import '../providers/offline_provider.dart';
import '../models/jellyfin_models.dart';
import 'package:go_router/go_router.dart';
import '../widgets/add_to_playlist_sheet.dart';
import '../providers/auth_provider.dart';
import '../providers/library_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/offline_badge.dart';
import '../widgets/player_download_button.dart';
import '../utils/formatters.dart';
import '../services/favorites_store.dart';

class PlayerScreen extends ConsumerStatefulWidget {
  const PlayerScreen({super.key});

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _heartController;

  @override
  void initState() {
    super.initState();
    _heartController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void dispose() {
    _heartController.dispose();
    super.dispose();
  }

  Future<void> _toggleLike(JellyfinTrack track) async {
    final service = ref.read(musicServiceProvider);
    if (service == null) return;
    final messenger = ScaffoldMessenger.of(context);
    unawaited(_heartController.forward().then((_) {
      if (mounted) _heartController.reverse();
    }));
    final saved = await FavoritesStore.toggle(service, track.id);
    if (!saved) {
      messenger.showSnackBar(const SnackBar(
        content: Text("Couldn't reach the server, so the like was not saved"),
      ));
    }
  }

  String? _artUrl(JellyfinTrack? track) {
    if (track == null) return null;
    if (track.id.startsWith('podcast_')) {
      return track.imageTag;
    }
    final service = ref.read(musicServiceProvider);
    if (service == null) return null;
    if (track.imageTag != null) {
      return service.getImageUrl(track.id, track.imageTag!);
    }
    if (track.albumId.isNotEmpty) {
      return service.getAlbumArtUrl(track.albumId);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final queueState = ref.watch(queueNotifierProvider);
    final queueNotifier = ref.read(queueNotifierProvider.notifier);
    final track = queueState.currentTrack;

    final artUrl = _artUrl(track);
    final duration = queueState.duration ?? Duration.zero;
    final position = queueState.position;
    final progress = (duration.inMilliseconds > 0)
        ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      body: Stack(
        children: [
          // Blurred background
          if (artUrl != null)
            Positioned.fill(
              child: CachedNetworkImage(
                imageUrl: artUrl,
                cacheManager: AppImageCache.manager,
                cacheKey: AppImageCache.keyFor(artUrl),
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) =>
                    Container(color: AppColors.background),
              ),
            ),
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 60, sigmaY: 60),
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xBB1a0533),
                      Color(0xEE0a0a1a),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Content
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (_landscapeArtSide(constraints) != null) {
                  return _buildLandscape(constraints, artUrl, track, queueState,
                      queueNotifier, progress);
                }
                // Scrolls when the window is too short (short phones, small
                // landscape windows); identical to a plain Column otherwise.
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(minHeight: constraints.maxHeight),
                    child: Column(
                      children: [
                        _buildTopBar(queueState),
                        const SizedBox(height: 20),
                        _buildArt(artUrl,
                            maxSide: constraints.maxHeight < 600
                                ? math.max(120.0, constraints.maxHeight * 0.4)
                                : double.infinity),
                        const SizedBox(height: 32),
                        _buildTrackInfo(track),
                        const SizedBox(height: 24),
                        _buildSeekBar(queueState, queueNotifier, progress),
                        const SizedBox(height: 16),
                        _buildControls(queueState, queueNotifier),
                        const SizedBox(height: 24),
                        _buildExtras(track),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  static const _landscapePad = 16.0;
  static const _minRightPane = 320.0;

  /// Side of the square art in landscape, or null when the window is not
  /// wide enough to leave the right pane [_minRightPane] (use portrait).
  double? _landscapeArtSide(BoxConstraints c) {
    if (c.maxWidth <= c.maxHeight) return null;
    final side = math
        .min(c.maxHeight - _landscapePad * 2, c.maxWidth * 0.45)
        .clamp(0.0, double.infinity);
    final right = c.maxWidth - side - _landscapePad * 2;
    return right < _minRightPane ? null : side;
  }

  /// Landscape (Layout A): square art filling the height on the left, the
  /// rest in a scrollable column on the right.
  Widget _buildLandscape(
    BoxConstraints constraints,
    String? artUrl,
    JellyfinTrack? track,
    QueueState queueState,
    QueueNotifier queueNotifier,
    double progress,
  ) {
    final side = _landscapeArtSide(constraints)!;
    return Row(
      children: [
        Padding(
          padding: const EdgeInsets.all(_landscapePad),
          child: SizedBox(
              width: side,
              height: side,
              child: _buildArt(artUrl, horizontalPadding: 0)),
        ),
        Expanded(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildTopBar(queueState),
                  _buildTrackInfo(track),
                  const SizedBox(height: 8),
                  _buildSeekBar(queueState, queueNotifier, progress),
                  _buildControls(queueState, queueNotifier),
                  const SizedBox(height: 8),
                  _buildExtras(track),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTopBar(QueueState queueState) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_down_rounded,
                color: AppColors.textPrimary, size: 32),
            onPressed: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: Center(
              child: Text(
                queueState.sourceTitle != null
                    ? 'Playing from ${queueState.sourceTitle}'
                    : 'Now Playing',
                style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w500),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const OfflineBadge(),
          IconButton(
            icon: const Icon(Icons.queue_music_rounded,
                color: AppColors.textPrimary),
            onPressed: () => _showQueue(context, ref, queueState),
          ),
        ],
      ),
    );
  }

  Widget _buildArt(String? artUrl,
      {double horizontalPadding = 32, double maxSide = double.infinity}) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxSide),
          child: Hero(
            tag: 'player_art',
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 40,
                    spreadRadius: 4,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: artUrl != null
                      ? CachedNetworkImage(
                          imageUrl: artUrl,
                          cacheManager: AppImageCache.manager,
                          cacheKey: AppImageCache.keyFor(artUrl),
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                              color: AppColors.card,
                              child: const Icon(Icons.album,
                                  size: 80, color: AppColors.textMuted)),
                          errorWidget: (_, __, ___) => Container(
                              color: AppColors.card,
                              child: const Icon(Icons.album,
                                  size: 80, color: AppColors.textMuted)),
                        )
                      : Container(
                          color: AppColors.card,
                          child: const Icon(Icons.album,
                              size: 80, color: AppColors.textMuted),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTrackInfo(JellyfinTrack? track) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  track?.name ?? 'Nothing Playing',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                if (track != null) ...[
                  Builder(
                    builder: (context) {
                      final artists =
                          ref.watch(artistsProvider).valueOrNull ?? [];
                      final artistName =
                          track.artists.firstOrNull ?? track.albumArtist;
                      JellyfinArtist? artistObj;
                      for (final a in artists) {
                        if (a.name.toLowerCase() == artistName.toLowerCase()) {
                          artistObj = a;
                          break;
                        }
                      }

                      final artistId = artistObj?.id;
                      return MouseRegion(
                        cursor: artistId != null
                            ? SystemMouseCursors.click
                            : SystemMouseCursors.basic,
                        child: GestureDetector(
                          onTap: artistId != null
                              ? () {
                                  context.push('/artist/$artistId');
                                }
                              : null,
                          child: Text(
                            track.artists.isNotEmpty
                                ? track.artists.join(', ')
                                : track.albumArtist,
                            style: TextStyle(
                              color: artistObj != null
                                  ? AppColors.primaryLight
                                  : AppColors.textSecondary,
                              fontSize: 15,
                              fontWeight: artistObj != null
                                  ? FontWeight.w500
                                  : FontWeight.normal,
                              decoration: artistObj != null
                                  ? TextDecoration.underline
                                  : null,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      );
                    },
                  ),
                  if (track.albumName.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: () {
                          context.push('/album/${track.albumId}');
                        },
                        child: Text(
                          track.albumName,
                          style: const TextStyle(
                            color: AppColors.secondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            decoration: TextDecoration.underline,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
          // Podcast episodes cannot be liked on the server.
          if (track != null && !track.id.startsWith('podcast_'))
            ValueListenableBuilder<int>(
              valueListenable: FavoritesStore.revision,
              builder: (context, _, __) {
                final liked = FavoritesStore.isFavorite(track.id);
                return ScaleTransition(
                  scale: Tween(begin: 1.0, end: 1.3).animate(
                    CurvedAnimation(
                      parent: _heartController,
                      curve: Curves.easeOut,
                    ),
                  ),
                  child: IconButton(
                    tooltip: liked ? 'Unlike' : 'Like',
                    icon: Icon(
                      liked
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: AppColors.accent,
                      size: 28,
                    ),
                    onPressed: () => _toggleLike(track),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildSeekBar(
      QueueState queueState, QueueNotifier queueNotifier, double progress) {
    final duration = queueState.duration ?? Duration.zero;
    final position = queueState.position;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          SliderTheme(
            data: SliderThemeData(
              trackHeight: 3,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
              activeTrackColor: AppColors.primary,
              inactiveTrackColor: AppColors.surfaceVariant,
              thumbColor: Colors.white,
              overlayColor: AppColors.primary.withValues(alpha: 0.15),
            ),
            child: Slider(
              value: progress.toDouble(),
              onChanged: (v) {
                final target = Duration(
                    milliseconds: (v * duration.inMilliseconds).round());
                queueNotifier.seek(target);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(formatDuration(position),
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 12)),
                Text(formatDuration(duration),
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControls(QueueState queueState, QueueNotifier queueNotifier) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: PlayerControlsRow(
        queueState: queueState,
        onPlay: queueNotifier.play,
        onPause: queueNotifier.pause,
        onPrevious: queueNotifier.skipToPrevious,
        onNext: queueNotifier.skipToNext,
        onSkipEpisode: queueNotifier.skipEpisode,
        onShuffleMode: queueNotifier.setShuffleMode,
        onRepeatMode: queueNotifier.setRepeatMode,
      ),
    );
  }

  Widget _buildExtras(JellyfinTrack? track) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        PlayerDownloadButton(track: track),
        const SizedBox(width: 24),
        IconButton(
          icon: const Icon(Icons.playlist_add_rounded,
              color: AppColors.textSecondary, size: 28),
          onPressed: () {
            if (track != null) {
              showAddToPlaylistBottomSheet(context, ref, track);
            }
          },
        ),
      ],
    );
  }

  void _showQueue(BuildContext context, WidgetRef ref, QueueState queueState) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.3,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, scrollCtrl) => Consumer(builder: (_, ref, __) {
          final live = ref.watch(queueNotifierProvider);
          final playability = ref.watch(playabilityProvider);
          // Unplayable items are hidden, not removed; `entry.key` stays the
          // real queue index for taps.
          final entries =
              playableQueueEntries(live.tracks, playability.canPlay);
          return Column(
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                decoration: BoxDecoration(
                    color: AppColors.textMuted,
                    borderRadius: BorderRadius.circular(2)),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    Text('Queue',
                        style: Theme.of(context).textTheme.headlineSmall),
                    const Spacer(),
                    Text('${entries.length} tracks',
                        style: const TextStyle(
                            color: AppColors.textMuted, fontSize: 13)),
                  ],
                ),
              ),
              Expanded(
                child: ReorderableListView.builder(
                  scrollController: scrollCtrl,
                  itemCount: entries.length,
                  // ignore: deprecated_member_use
                  onReorder: (_, __) {},
                  itemBuilder: (_, i) {
                    final qi = entries[i].key;
                    final t = entries[i].value;
                    final isCurrent = qi == live.currentIndex;
                    return ListTile(
                      key: ValueKey(t.id),
                      leading: CircleAvatar(
                        backgroundColor: isCurrent
                            ? AppColors.primary
                            : AppColors.surfaceVariant,
                        child: Text(
                          '${i + 1}',
                          style: TextStyle(
                              color: isCurrent
                                  ? Colors.white
                                  : AppColors.textMuted,
                              fontSize: 12),
                        ),
                      ),
                      title: Text(t.name,
                          style: TextStyle(
                              color: isCurrent
                                  ? AppColors.primary
                                  : AppColors.textPrimary,
                              fontWeight: isCurrent
                                  ? FontWeight.bold
                                  : FontWeight.normal)),
                      subtitle: Text(t.artists.join(', '),
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 12)),
                      onTap: () {
                        ref
                            .read(queueNotifierProvider.notifier)
                            .skipToQueueItem(qi);
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Control widgets
// ---------------------------------------------------------------------------

/// Transport controls. Music: shuffle, prev, play/pause, next, repeat.
/// Podcast: back 15, play/pause, forward 15, skip episode.
class PlayerControlsRow extends StatelessWidget {
  final QueueState queueState;
  final VoidCallback onPlay;
  final VoidCallback onPause;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onSkipEpisode;
  final void Function(AudioServiceShuffleMode) onShuffleMode;
  final void Function(AudioServiceRepeatMode) onRepeatMode;

  const PlayerControlsRow({
    super.key,
    required this.queueState,
    required this.onPlay,
    required this.onPause,
    required this.onPrevious,
    required this.onNext,
    required this.onSkipEpisode,
    required this.onShuffleMode,
    required this.onRepeatMode,
  });

  @override
  Widget build(BuildContext context) {
    final isPodcast =
        queueState.currentTrack?.id.startsWith('podcast_') ?? false;
    final playPause = _PlayPauseButton(
      isPlaying: queueState.isPlaying,
      isLoading: queueState.isLoading,
      onPressed: queueState.isPlaying ? onPause : onPlay,
    );

    if (isPodcast) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _ControlIconButton(
            icon: Icons.replay_10_rounded,
            size: 36,
            onPressed: onPrevious,
          ),
          playPause,
          _ControlIconButton(
            icon: Icons.forward_10_rounded,
            size: 36,
            onPressed: onNext,
          ),
          IconButton(
            key: const Key('player-skip-episode'),
            tooltip: 'Skip episode',
            icon: const Icon(Icons.skip_next_rounded,
                color: AppColors.textSecondary, size: 36),
            onPressed: onSkipEpisode,
          ),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        IconButton(
          icon: Icon(
            Icons.shuffle_rounded,
            color: queueState.shuffleMode == AudioServiceShuffleMode.all
                ? AppColors.primary
                : AppColors.textSecondary,
            size: 22,
          ),
          onPressed: () {
            final isShuffled =
                queueState.shuffleMode == AudioServiceShuffleMode.all;
            onShuffleMode(isShuffled
                ? AudioServiceShuffleMode.none
                : AudioServiceShuffleMode.all);
          },
        ),
        _ControlIconButton(
          icon: Icons.skip_previous_rounded,
          size: 36,
          onPressed: onPrevious,
        ),
        playPause,
        _ControlIconButton(
          icon: Icons.skip_next_rounded,
          size: 36,
          onPressed: onNext,
        ),
        IconButton(
          icon: Icon(
            queueState.repeatMode == AudioServiceRepeatMode.one
                ? Icons.repeat_one_rounded
                : Icons.repeat_rounded,
            color: queueState.repeatMode != AudioServiceRepeatMode.none
                ? AppColors.primary
                : AppColors.textSecondary,
            size: 22,
          ),
          onPressed: () {
            final nextMode =
                queueState.repeatMode == AudioServiceRepeatMode.none
                    ? AudioServiceRepeatMode.all
                    : queueState.repeatMode == AudioServiceRepeatMode.all
                        ? AudioServiceRepeatMode.one
                        : AudioServiceRepeatMode.none;
            onRepeatMode(nextMode);
          },
        ),
      ],
    );
  }
}

class _ControlIconButton extends StatelessWidget {
  final IconData icon;
  final double size;
  final VoidCallback onPressed;

  const _ControlIconButton({
    required this.icon,
    required this.size,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, color: AppColors.textSecondary, size: size),
      onPressed: onPressed,
    );
  }
}

class _PlayPauseButton extends StatelessWidget {
  final bool isPlaying;
  final bool isLoading;
  final VoidCallback onPressed;

  const _PlayPauseButton({
    required this.isPlaying,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const Key('player-play-pause'),
      onTap: onPressed,
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: [AppColors.primary, AppColors.primaryDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.5),
              blurRadius: 24,
              spreadRadius: 2,
            ),
          ],
        ),
        child: isLoading
            ? const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation(Colors.white)),
                ),
              )
            : Icon(
                isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: Colors.white,
                size: 38,
              ),
      ),
    );
  }
}
