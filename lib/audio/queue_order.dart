import 'dart:math';

import 'package:just_audio/just_audio.dart' show LoopMode;

import '../models/jellyfin_models.dart';

/// Pure queue-ordering helpers used by the audio handler's shuffle support.
///
/// The queue is always `[source tracks..., smart-continue tail...]`, where the
/// first `sourceLength` entries are the album/playlist/mix that was played.
/// Shuffle only ever reorders the source portion; the tail keeps its order.

/// Returns [tracks] shuffled for a fresh play. When [startIndex] is given that
/// track is placed first; otherwise a random track leads.
List<JellyfinTrack> shuffledForPlay(
  List<JellyfinTrack> tracks, {
  int? startIndex,
  Random? random,
}) {
  if (tracks.length < 2) return List<JellyfinTrack>.from(tracks);
  final rng = random ?? Random();
  final rest = List<JellyfinTrack>.from(tracks);
  final first = rest.removeAt(startIndex ?? rng.nextInt(rest.length));
  rest.shuffle(rng);
  return [first, ...rest];
}

/// Returns [queue] with the not-yet-played source tracks (after
/// [currentIndex], before [sourceLength]) shuffled. Everything else stays put.
List<JellyfinTrack> shuffleUpcoming(
  List<JellyfinTrack> queue,
  int currentIndex,
  int sourceLength, {
  Random? random,
}) {
  final end = min(sourceLength, queue.length);
  final start = currentIndex + 1;
  if (start >= end) return List<JellyfinTrack>.from(queue);
  final upcoming = queue.sublist(start, end)..shuffle(random ?? Random());
  return [...queue.sublist(0, start), ...upcoming, ...queue.sublist(end)];
}

/// Returns [queue] with its source portion put back into [sourceOrder],
/// together with the new index of the track at [currentIndex].
///
/// If the current track is not part of the source (playback has moved into
/// the smart-continue tail) the queue is returned unchanged.
({List<JellyfinTrack> queue, int currentIndex}) restoreSourceOrder(
  List<JellyfinTrack> queue,
  int currentIndex,
  List<JellyfinTrack> sourceOrder,
  int sourceLength,
) {
  final end = min(sourceLength, queue.length);
  if (currentIndex < 0 || currentIndex >= end || sourceOrder.length != end) {
    return (queue: List<JellyfinTrack>.from(queue), currentIndex: currentIndex);
  }
  final restored = [...sourceOrder, ...queue.sublist(end)];
  final newIndex = sourceOrder.indexWhere((t) => t.id == queue[currentIndex].id);
  if (newIndex == -1) {
    return (queue: List<JellyfinTrack>.from(queue), currentIndex: currentIndex);
  }
  return (queue: restored, currentIndex: newIndex);
}

/// First index >= [from] whose track [canPlay], or null if none.
int? nextPlayableIndex(
  List<JellyfinTrack> queue,
  int from,
  bool Function(JellyfinTrack) canPlay,
) {
  for (var i = max(from, 0); i < queue.length; i++) {
    if (canPlay(queue[i])) return i;
  }
  return null;
}

/// The queue entries to show, as (real queue index, track). Unplayable
/// tracks are hidden, not removed, so the indices stay valid for taps.
List<MapEntry<int, JellyfinTrack>> playableQueueEntries(
  List<JellyfinTrack> queue,
  bool Function(JellyfinTrack) canPlay,
) =>
    [
      for (var i = 0; i < queue.length; i++)
        if (canPlay(queue[i])) MapEntry(i, queue[i]),
    ];

/// Last index <= [from] whose track [canPlay], or null if none.
int? previousPlayableIndex(
  List<JellyfinTrack> queue,
  int from,
  bool Function(JellyfinTrack) canPlay,
) {
  for (var i = min(from, queue.length - 1); i >= 0; i--) {
    if (canPlay(queue[i])) return i;
  }
  return null;
}

/// How far into a song of [length] it counts as played: halfway or 30
/// seconds, whichever comes first.
Duration listenMark(Duration length) {
  const most = Duration(seconds: 30);
  final half = length ~/ 2;
  return half < most ? half : most;
}

/// First playable index before [before] (used to wrap round on repeat-all).
int? wrapPlayableIndex(
  List<JellyfinTrack> queue,
  int before,
  bool Function(JellyfinTrack) canPlay,
) {
  for (var i = 0; i < min(before, queue.length); i++) {
    if (canPlay(queue[i])) return i;
  }
  return null;
}

/// Where "previous" should seek (after the restart-if-past-5s rule), or null
/// to restart the current track. Mirrors just_audio: repeat-one restarts,
/// repeat-all wraps from the start to the last playable track.
int? previousTarget(
  List<JellyfinTrack> queue,
  int current,
  LoopMode loopMode,
  bool Function(JellyfinTrack) canPlay,
) {
  if (loopMode == LoopMode.one) return null;
  final prev = previousPlayableIndex(queue, current - 1, canPlay);
  if (prev != null || loopMode != LoopMode.all) return prev;
  final last = previousPlayableIndex(queue, queue.length - 1, canPlay);
  return last == current ? null : last;
}

/// Library tracks smart continue may recommend from: playable right now
/// (offline, only downloads) and not already in [queue]. Recommending
/// anything else would append rows that are hidden and skipped.
List<JellyfinTrack> smartContinueCandidates({
  required List<JellyfinTrack> library,
  required List<JellyfinTrack> queue,
  required bool Function(JellyfinTrack) canPlay,
}) {
  final queued = {for (final t in queue) t.id};
  return [
    for (final t in library)
      if (!queued.contains(t.id) && canPlay(t)) t,
  ];
}
