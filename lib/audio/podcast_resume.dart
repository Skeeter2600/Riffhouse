import '../models/jellyfin_models.dart';

/// Resume only when there is progress and more than 30 s left. An unknown
/// duration (0) still resumes.
bool shouldResume(Duration saved, Duration duration) =>
    saved > Duration.zero &&
    (duration <= Duration.zero ||
        saved < duration - const Duration(seconds: 30));

/// Gates podcast position saves so the transient position 0 right after a
/// track change (before the resume seek settles) never overwrites a saved
/// resume point, and a stale resume cannot unlock a different track.
class PodcastPositionGate {
  String? _trackId;
  bool _ready = false;

  void begin(String trackId) {
    _trackId = trackId;
    _ready = false;
  }

  void markReady(String trackId) {
    if (_trackId == trackId) _ready = true;
  }

  void invalidate() => _ready = false;

  bool allowSave(String? activeTrackId, Duration pos) =>
      _ready && activeTrackId == _trackId && pos > Duration.zero;
}

enum SkipAction { next, continueSeries, stop, done }

/// What skip-episode should do. Call first without [continueAppended]; after
/// running continue-the-series pass whether it appended anything.
SkipAction resolveSkip({required bool hasNext, bool? continueAppended}) {
  if (hasNext) return SkipAction.next;
  if (continueAppended == null) return SkipAction.continueSeries;
  return continueAppended ? SkipAction.done : SkipAction.stop;
}

/// The guid of the podcast episode that just played to its end, when the
/// player moved on from queue item [previousIndex] by itself. Seeks (user
/// skips, skip-episode) are not [autoAdvanced] and never finish an episode;
/// neither does repeat-one replaying the same item.
String? finishedEpisodeOnAdvance({
  required bool autoAdvanced,
  required int? previousIndex,
  required int? currentIndex,
  required List<JellyfinTrack> queue,
}) {
  if (!autoAdvanced || previousIndex == null || previousIndex == currentIndex) {
    return null;
  }
  if (previousIndex < 0 || previousIndex >= queue.length) return null;
  const prefix = 'podcast_';
  final id = queue[previousIndex].id;
  return id.startsWith(prefix) ? id.substring(prefix.length) : null;
}
