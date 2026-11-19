import '../models/podcast_episode.dart';

/// The next newer episode of the same show after [currentGuid] that is unheard,
/// not already queued and playable. Null if the current episode is not in
/// [episodes] or nothing qualifies.
PodcastEpisode? nextEpisodeInSeries({
  required List<PodcastEpisode> episodes,
  required String currentGuid,
  required Set<String> listened,
  required Set<String> excludedGuids,
  required bool Function(PodcastEpisode) canPlay,
}) {
  final sorted = [...episodes]..sort((a, b) {
      final c = a.pubDate.compareTo(b.pubDate);
      return c != 0 ? c : a.guid.compareTo(b.guid);
    });
  final i = sorted.indexWhere((e) => e.guid == currentGuid);
  if (i < 0) return null;
  for (final e in sorted.skip(i + 1)) {
    if (!listened.contains(e.guid) &&
        !excludedGuids.contains(e.guid) &&
        canPlay(e)) {
      return e;
    }
  }
  return null;
}
