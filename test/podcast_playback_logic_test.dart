import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riffhouse/audio/podcast_resume.dart';
import 'package:riffhouse/audio/queue_notifier.dart';
import 'package:riffhouse/models/jellyfin_models.dart';
import 'package:riffhouse/screens/player_screen.dart';

JellyfinTrack track(String id) => JellyfinTrack(
      id: id,
      name: 'n',
      artists: const ['a'],
      albumArtist: 'a',
      albumId: 'al',
      albumName: 'al',
      genres: const [],
      durationMs: 1000,
      serverId: '',
    );

void main() {
  group('shouldResume', () {
    const dur = Duration(minutes: 30);
    test('needs > 0 and < duration - 30s', () {
      expect(shouldResume(Duration.zero, dur), isFalse);
      expect(shouldResume(const Duration(seconds: 1), dur), isTrue);
      expect(shouldResume(dur - const Duration(seconds: 31), dur), isTrue);
      expect(shouldResume(dur - const Duration(seconds: 30), dur), isFalse);
      expect(shouldResume(dur, dur), isFalse);
    });
    test('unknown duration still resumes', () {
      expect(shouldResume(const Duration(seconds: 5), Duration.zero), isTrue);
    });
  });

  group('PodcastPositionGate', () {
    test('drops saves until ready, for the same track only, and pos<=0', () {
      final g = PodcastPositionGate();
      g.begin('podcast_a');
      expect(g.allowSave('podcast_a', const Duration(seconds: 3)), isFalse);
      g.markReady('podcast_a');
      expect(g.allowSave('podcast_a', const Duration(seconds: 3)), isTrue);
      expect(g.allowSave('podcast_a', Duration.zero), isFalse);
      expect(g.allowSave('podcast_b', const Duration(seconds: 3)), isFalse);
    });
    test('late markReady for a previous track is ignored', () {
      final g = PodcastPositionGate();
      g.begin('podcast_a');
      g.begin('podcast_b');
      g.markReady('podcast_a');
      expect(g.allowSave('podcast_b', const Duration(seconds: 3)), isFalse);
      g.markReady('podcast_b');
      expect(g.allowSave('podcast_b', const Duration(seconds: 3)), isTrue);
    });
    test('invalidate blocks saves', () {
      final g = PodcastPositionGate()..begin('podcast_a');
      g.markReady('podcast_a');
      g.invalidate();
      expect(g.allowSave('podcast_a', const Duration(seconds: 3)), isFalse);
    });
  });

  group('resolveSkip', () {
    test('next item exists -> next', () {
      expect(resolveSkip(hasNext: true), SkipAction.next);
    });
    test('nothing queued -> continue series', () {
      expect(resolveSkip(hasNext: false), SkipAction.continueSeries);
    });
    test('continue found nothing -> stop', () {
      expect(resolveSkip(hasNext: false, continueAppended: false),
          SkipAction.stop);
    });
    test('continue appended -> done', () {
      expect(resolveSkip(hasNext: false, continueAppended: true),
          SkipAction.done);
    });
  });

  group('PlayerControlsRow', () {
    Future<List<String>> pump(WidgetTester t, String id, bool playing) async {
      final calls = <String>[];
      await t.pumpWidget(MaterialApp(
        home: Scaffold(
          body: PlayerControlsRow(
            queueState: QueueState(tracks: [track(id)], isPlaying: playing),
            onPlay: () => calls.add('play'),
            onPause: () => calls.add('pause'),
            onPrevious: () => calls.add('prev'),
            onNext: () => calls.add('next'),
            onSkipEpisode: () => calls.add('skipEpisode'),
            onShuffleMode: (_) => calls.add('shuffle'),
            onRepeatMode: (_) => calls.add('repeat'),
          ),
        ),
      ));
      return calls;
    }

    testWidgets('podcast shows skip episode, hides shuffle/repeat',
        (t) async {
      final calls = await pump(t, 'podcast_x', false);
      expect(find.byKey(const Key('player-skip-episode')), findsOneWidget);
      expect(find.byTooltip('Skip episode'), findsOneWidget);
      expect(find.byIcon(Icons.shuffle_rounded), findsNothing);
      expect(find.byIcon(Icons.repeat_rounded), findsNothing);
      await t.tap(find.byKey(const Key('player-skip-episode')));
      expect(calls, ['skipEpisode']);
    });

    testWidgets('music row unchanged', (t) async {
      final calls = await pump(t, 'song1', false);
      expect(find.byKey(const Key('player-skip-episode')), findsNothing);
      expect(find.byIcon(Icons.shuffle_rounded), findsOneWidget);
      expect(find.byIcon(Icons.repeat_rounded), findsOneWidget);
      expect(find.byIcon(Icons.skip_previous_rounded), findsOneWidget);
      expect(find.byIcon(Icons.skip_next_rounded), findsOneWidget);
      await t.tap(find.byIcon(Icons.skip_next_rounded));
      expect(calls, ['next']);
    });
  });

  group('finishedEpisodeOnAdvance', () {
    final queue = [track('podcast_g1'), track('podcast_g2'), track('m1')];

    test('a podcast the player auto-advanced off has finished', () {
      expect(
          finishedEpisodeOnAdvance(
              autoAdvanced: true, previousIndex: 0, currentIndex: 1, queue: queue),
          'g1');
    });

    test('seeks and skips (user skip, skip-episode) never finish it', () {
      expect(
          finishedEpisodeOnAdvance(
              autoAdvanced: false, previousIndex: 0, currentIndex: 1, queue: queue),
          isNull);
    });

    test('music, repeat-one and unknown indexes are ignored', () {
      expect(
          finishedEpisodeOnAdvance(
              autoAdvanced: true, previousIndex: 2, currentIndex: 0, queue: queue),
          isNull);
      expect(
          finishedEpisodeOnAdvance(
              autoAdvanced: true, previousIndex: 1, currentIndex: 1, queue: queue),
          isNull);
      expect(
          finishedEpisodeOnAdvance(
              autoAdvanced: true, previousIndex: null, currentIndex: 1, queue: queue),
          isNull);
      expect(
          finishedEpisodeOnAdvance(
              autoAdvanced: true, previousIndex: 5, currentIndex: 1, queue: queue),
          isNull);
    });
  });
}
