import 'package:flutter_test/flutter_test.dart';
import 'package:riffhouse/audio/next_episode.dart';
import 'package:riffhouse/models/podcast_episode.dart';
import 'package:riffhouse/offline/podcast_positions.dart';
import 'package:shared_preferences/shared_preferences.dart';

PodcastEpisode ep(int n) => PodcastEpisode(
      guid: 'g$n',
      title: 'Episode $n',
      description: '',
      streamUrl: 'https://example.com/$n.mp3',
      pubDate: DateTime(2026, 1, n),
      imageUrl: '',
      duration: const Duration(minutes: 30),
      podcastFeedId: 'feed',
      podcastTitle: 'Show',
      podcastPublisher: 'Pub',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Deliberately shuffled; the function must sort by pubDate itself.
  final episodes = [ep(5), ep(1), ep(4), ep(3), ep(2)];

  String? next({
    String current = 'g3',
    Set<String> listened = const {'g1'},
    Set<String> excluded = const {},
    bool Function(PodcastEpisode)? canPlay,
    List<PodcastEpisode>? eps,
  }) =>
      nextEpisodeInSeries(
        episodes: eps ?? episodes,
        currentGuid: current,
        listened: listened,
        excludedGuids: excluded,
        canPlay: canPlay ?? (_) => true,
      )?.guid;

  group('nextEpisodeInSeries', () {
    test('picks next newer unheard, not the oldest in the catalogue', () {
      expect(next(), 'g4');
    });
    test('skips listened episodes', () {
      expect(next(listened: {'g1', 'g4'}), 'g5');
    });
    test('null when nothing newer', () {
      expect(next(current: 'g5'), isNull);
    });
    test('respects excludedGuids', () {
      expect(next(excluded: {'g4'}), 'g5');
    });
    test('respects canPlay', () {
      expect(next(canPlay: (e) => e.guid != 'g4'), 'g5');
    });
    test('equal pubDate ties break by guid', () {
      final a = PodcastEpisode(
          guid: 'a', title: '', description: '', streamUrl: '',
          pubDate: DateTime(2026, 2, 1), imageUrl: '',
          duration: Duration.zero, podcastFeedId: 'f',
          podcastTitle: 't', podcastPublisher: 'p');
      final b = PodcastEpisode(
          guid: 'b', title: '', description: '', streamUrl: '',
          pubDate: DateTime(2026, 2, 1), imageUrl: '',
          duration: Duration.zero, podcastFeedId: 'f',
          podcastTitle: 't', podcastPublisher: 'p');
      expect(next(current: 'a', listened: {}, eps: [b, a]), 'b');
      expect(next(current: 'b', listened: {}, eps: [a, b]), isNull);
    });
    test('null when current missing', () {
      expect(next(current: 'nope'), isNull);
    });
  });

  group('PodcastPositions', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('save/get/clear round-trip', () async {
      expect(await PodcastPositions.get('a'), isNull);
      await PodcastPositions.save('a', const Duration(seconds: 90));
      await PodcastPositions.save('b', const Duration(seconds: 5));
      expect(await PodcastPositions.get('a'), const Duration(seconds: 90));
      await PodcastPositions.clear('a');
      expect(await PodcastPositions.get('a'), isNull);
      expect(await PodcastPositions.get('b'), const Duration(seconds: 5));
    });
  });
}
