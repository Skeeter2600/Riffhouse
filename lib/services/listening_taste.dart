import 'dart:math';

import '../database/app_database.dart' show Play, PlaybackRecord;

/// What the listening history says about songs: which ones get played
/// together, and which ones get skipped.
class ListeningTaste {
  /// Songs counted as played further apart than this are separate sittings.
  static const maxGap = Duration(minutes: 30);

  final Map<String, Map<String, int>> _links;
  final Map<String, double> _skipRates;

  ListeningTaste._(this._links, this._skipRates);

  /// [plays] oldest first. A song skipped early is not in the log, so the
  /// songs around it are linked to each other.
  factory ListeningTaste.from(
      List<Play> plays, Iterable<PlaybackRecord> records) {
    final links = <String, Map<String, int>>{};
    final lateSkips = <String, int>{};
    void link(String a, String b) =>
        (links[a] ??= {}).update(b, (n) => n + 1, ifAbsent: () => 1);

    for (var i = 0; i < plays.length; i++) {
      final id = plays[i].jellyfinId;
      if (plays[i].skipped) lateSkips[id] = (lateSkips[id] ?? 0) + 1;
      if (i == 0) continue;
      final before = plays[i - 1];
      if (before.jellyfinId == id ||
          plays[i].playedAt.difference(before.playedAt) > maxGap) {
        continue;
      }
      link(before.jellyfinId, id);
      link(id, before.jellyfinId);
    }

    return ListeningTaste._(links, {
      for (final r in records)
        // One skip says little; it may just not have fitted the moment.
        if (r.skipCount + (lateSkips[r.jellyfinId] ?? 0) case final skips
            when skips >= 2)
          r.jellyfinId: min(1, skips / max(1, r.playCount + r.skipCount)),
    });
  }

  /// How often each song was played right before or after one of [ids].
  Map<String, int> linkCounts(Iterable<String> ids) {
    final result = <String, int>{};
    for (final id in ids.toSet()) {
      _links[id]?.forEach((other, n) {
        result[other] = (result[other] ?? 0) + n;
      });
    }
    return result;
  }

  /// Share of the times [id] came up that it was skipped, 0 to 1.
  double skipRate(String id) => _skipRates[id] ?? 0;
}

/// Turns a number of links into 0 to 1: the first counts most, and no amount
/// of repeats can outweigh everything else.
double linkStrength(int? links) => links == null ? 0 : links / (links + 1);

/// Shuffles [items] so that heavier ones tend to come first. Everything
/// with a weight above 0 keeps a chance of any place.
List<T> weightedShuffle<T>(
    Iterable<T> items, double Function(T) weight, Random rng) {
  final keyed = [
    for (final item in items)
      (item: item, key: log(1 - rng.nextDouble()) / max(weight(item), 1e-6)),
  ]..sort((a, b) => b.key.compareTo(a.key));
  return [for (final k in keyed) k.item];
}
