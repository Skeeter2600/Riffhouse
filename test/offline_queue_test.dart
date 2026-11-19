import 'package:flutter_test/flutter_test.dart';
import 'package:riffhouse/audio/queue_order.dart';
import 'package:riffhouse/models/jellyfin_models.dart';

JellyfinTrack track(String id) => JellyfinTrack(
      id: id,
      name: id,
      artists: const [],
      albumArtist: '',
      albumId: '',
      albumName: '',
      genres: const [],
      durationMs: 1000,
      serverId: '',
    );

void main() {
  final queue = [for (final id in ['a', 'b', 'c', 'd', 'e']) track(id)];
  bool onlyAE(JellyfinTrack t) => t.id == 'a' || t.id == 'e';

  group('nextPlayableIndex', () {
    test('skips a run of unplayable tracks', () {
      expect(nextPlayableIndex(queue, 1, onlyAE), 4);
    });

    test('returns from itself when playable', () {
      expect(nextPlayableIndex(queue, 0, onlyAE), 0);
    });

    test('returns null when nothing playable remains', () {
      expect(nextPlayableIndex(queue, 1, (t) => t.id == 'a'), isNull);
      expect(nextPlayableIndex(queue, 5, (_) => true), isNull);
    });
  });

  group('previousPlayableIndex', () {
    test('finds the closest earlier playable track, inclusive', () {
      expect(previousPlayableIndex(queue, 3, onlyAE), 0);
      expect(previousPlayableIndex(queue, 4, onlyAE), 4);
    });

    test('returns null when nothing playable lies behind', () {
      expect(previousPlayableIndex(queue, 3, (t) => t.id == 'e'), isNull);
      expect(previousPlayableIndex(queue, -1, (_) => true), isNull);
    });
  });

  group('wrapPlayableIndex', () {
    test('first playable track before the given index', () {
      expect(wrapPlayableIndex(queue, 4, onlyAE), 0);
    });

    test('null when nothing playable before it', () {
      expect(wrapPlayableIndex(queue, 4, (t) => t.id == 'e'), isNull);
      expect(wrapPlayableIndex(queue, 0, (_) => true), isNull);
    });
  });

  group('playableQueueEntries', () {
    test('hides unplayable tracks but keeps real queue indices', () {
      final entries = playableQueueEntries(queue, onlyAE);
      expect(entries.map((e) => e.key), [0, 4]);
      expect(entries.map((e) => e.value.id), ['a', 'e']);
    });

    test('shows everything when all playable', () {
      expect(playableQueueEntries(queue, (_) => true).length, 5);
    });
  });
}
