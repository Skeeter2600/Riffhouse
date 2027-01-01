import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:riffhouse/audio/audio_handler.dart';
import 'package:riffhouse/audio/queue_notifier.dart';
import 'package:riffhouse/database/app_database.dart';
import 'package:riffhouse/models/jellyfin_models.dart';
import 'package:riffhouse/models/podcast_episode.dart';
import 'package:riffhouse/models/podcast_feed.dart';
import 'package:riffhouse/offline/download_registry.dart';
import 'package:riffhouse/offline/podcast_download_store.dart';
import 'package:riffhouse/providers/auth_provider.dart';
import 'package:riffhouse/providers/download_provider.dart';
import 'package:riffhouse/providers/library_provider.dart';
import 'package:riffhouse/providers/offline_provider.dart';
import 'package:riffhouse/providers/podcast_download_provider.dart';
import 'package:riffhouse/providers/podcast_provider.dart';
import 'package:riffhouse/providers/update_provider.dart';
import 'package:riffhouse/router/app_router.dart';
import 'package:riffhouse/screens/downloads_screen.dart';
import 'package:riffhouse/screens/library_screen.dart';
import 'package:riffhouse/screens/login_screen.dart';
import 'package:riffhouse/screens/playlists_screen.dart';
import 'package:riffhouse/screens/podcasts_screen.dart';
import 'package:riffhouse/screens/settings_screen.dart';
import 'package:riffhouse/services/cache_service.dart';
import 'package:riffhouse/services/jellyfin_service.dart';
import 'package:riffhouse/services/podcast_service.dart';
import 'package:riffhouse/services/update_service.dart';

class _Online extends OfflineStatusNotifier {
  @override
  OfflineStatus build() => const OfflineStatus();
}

class _Registry extends Fake implements DownloadRegistry {
  @override
  List<String> playlistTrackIds(String playlistId) => const [];
  @override
  bool isTrackDownloaded(String id) => false;
}

class _Downloads extends DownloadNotifier {
  @override
  DownloadState build() => const DownloadState();
}

class _Podcasts extends Fake implements PodcastService {
  @override
  Future<List<PodcastFeed>> getSubscribedFeeds() async => [
        for (var i = 0; i < 6; i++)
          PodcastFeed(
              id: 'f$i',
              title: 'Feed $i',
              publisher: 'Pub',
              rssUrl: 'https://x/$i',
              imageUrl: '',
              description: 'd',
              category: 'News'),
      ];

  @override
  Future<List<PodcastEpisode>> fetchRecentEpisodesAcrossAllFeeds() async => [
        for (var i = 0; i < 8; i++)
          PodcastEpisode(
              guid: 'g$i',
              title: 'Episode $i with a rather long title to wrap',
              description: 'desc',
              streamUrl: 'https://x/$i.mp3',
              pubDate: DateTime(2026, 1, 1 + i),
              imageUrl: '',
              duration: const Duration(minutes: 30),
              podcastFeedId: 'f0',
              podcastTitle: 'Feed 0',
              podcastPublisher: 'Pub'),
      ];

  @override
  Future<Set<String>> getListenedEpisodes() async => {};
}

class _Handler extends Fake implements JellyfinAudioHandler {
  @override
  bool get gaplessEnabled => true;
  @override
  bool get crossfadeEnabled => false;
  @override
  int get crossfadeSeconds => 3;
}

class _Updates extends UpdateNotifier {
  _Updates() : super(UpdateService());
}

class _PlaylistsFake extends PlaylistsNotifier {
  @override
  Future<List<JellyfinPlaylist>> build() async => [
        for (var i = 0; i < 12; i++)
          JellyfinPlaylist(id: 'p$i', name: 'Playlist $i', trackCount: 3),
      ];
}

class _Queue extends StateNotifier<QueueState> implements QueueNotifier {
  _Queue() : super(const QueueState());
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Cached extends CachedTracksNotifier {
  _Cached(this.tracks);
  final List<CachedTrack> tracks;
  @override
  Future<List<CachedTrack>> build() async => tracks;
}

class _Tracks extends TracksNotifier {
  @override
  Future<List<JellyfinTrack>> build() async => [];
}

/// A server that knows one artist, whatever is searched for.
class _ArtistSearch extends Fake implements MusicService {
  @override
  ServerType get type => ServerType.jellyfin;
  @override
  String get serverUrl => 'http://s';
  @override
  String get userId => 'u';
  @override
  Future<List<JellyfinTrack>> searchTracks(String query, {int limit = 50}) async =>
      [];
  @override
  Future<List<JellyfinAlbum>> searchAlbums(String query, {int limit = 20}) async =>
      [];
  @override
  Future<List<JellyfinArtist>> searchArtists(String query,
          {int limit = 10}) async =>
      const [JellyfinArtist(id: 'a', name: 'I Set The Sea On Fire')];
}

class _SignedIn extends StateNotifier<JellyfinUser?> implements AuthNotifier {
  _SignedIn()
      : super(const JellyfinUser(
            id: 'u', name: 'u', accessToken: 't', isAdmin: false));
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

const _landscape = Size(2400, 1080);
const _dpr = 2.625;

/// Shows [screen], or the whole app if it is null.
Future<void> _pump(WidgetTester tester, Widget? screen, Size size,
    {List<Override> extra = const []}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = _dpr;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      offlineStatusProvider.overrideWith(_Online.new),
      downloadRegistryProvider.overrideWithValue(_Registry()),
      downloadRegistryRevisionProvider.overrideWithValue(0),
      podcastDownloadRevisionProvider.overrideWithValue(0),
      downloadProvider.overrideWith(_Downloads.new),
      podcastServiceProvider.overrideWithValue(_Podcasts()),
      queueNotifierProvider.overrideWith((ref) => _Queue()),
      ...extra,
    ],
    child: screen == null
        ? Consumer(
            builder: (_, ref, __) =>
                MaterialApp.router(routerConfig: ref.watch(routerProvider)))
        : MaterialApp.router(
            routerConfig: GoRouter(
                routes: [GoRoute(path: '/', builder: (_, __) => screen)]),
          ),
  ));
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Scrolls the first vertical scrollable until [last] is visible, with no exception.
Future<void> _expectScrollsTo(WidgetTester tester, Finder last) async {
  expect(tester.takeException(), isNull);
  await tester.scrollUntilVisible(last, 300,
      scrollable: find
          .byWidgetPredicate((w) => w is Scrollable && w.axis == Axis.vertical)
          .first, maxScrolls: 200);
  expect(last, findsWidgets);
  expect(tester.takeException(), isNull);
}

void main() {
  late AppDatabase db;
  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase.forTesting(NativeDatabase.memory());
    PodcastDownloadStore.instance = PodcastDownloadStore(db, CacheService(db));
    DownloadRegistry.instance = _Registry();
  });
  tearDown(() => db.close());

  testWidgets('landscape home scrolls to the end', (tester) async {
    final albums = [
      for (var i = 0; i < 12; i++)
        JellyfinAlbum(
            id: 'a$i',
            name: 'Album $i',
            artist: 'Artist',
            trackCount: 1,
            genres: const ['Rock']),
    ];
    await _pump(tester, const LibraryScreen(), _landscape, extra: [
      musicServiceProvider.overrideWithValue(null),
      downloadedTracksProvider.overrideWith((ref) async => []),
      homeAlbumsProvider.overrideWithValue(AsyncValue.data(albums)),
      newAlbumsProvider.overrideWith(
          (ref) async => NewForYouData(albums: albums, isFallback: false)),
    ]);
    await _expectScrollsTo(tester, find.text('Album 11'));
  });

  testWidgets('an artist found by search offers their radio while typing', (tester) async {
    await _pump(tester, null, const Size(1080, 2424), extra: [
      authProvider.overrideWith((ref) => _SignedIn()),
      androidAutoSyncProvider.overrideWithValue(null),
      updateProvider.overrideWith((ref) => _Updates()),
      playlistsProvider.overrideWith(_PlaylistsFake.new),
      tracksProvider.overrideWith(_Tracks.new),
      homeAlbumsProvider.overrideWithValue(const AsyncValue.data([])),
      musicServiceProvider.overrideWithValue(_ArtistSearch()),
    ]);
    // The test font is too wide for a heading on the home page.
    tester.takeException();
    // With the keyboard open, as it is while typing.
    tester.view.viewInsets = const FakeViewPadding(bottom: 958);
    await tester.enterText(find.byType(TextField), 'i set the sea');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    expect(find.text('I Set The Sea On Fire'), findsOneWidget);
    expect(find.byIcon(Icons.radio_rounded).hitTestable(), findsOneWidget);
  });

  testWidgets('landscape playlists scrolls to the end', (tester) async {
    await _pump(tester, const PlaylistsScreen(), _landscape,
        extra: [playlistsProvider.overrideWith(_PlaylistsFake.new)]);
    await _expectScrollsTo(tester, find.text('Playlist 11'));
  });

  testWidgets('landscape podcasts scrolls to the end', (tester) async {
    await _pump(tester, const PodcastsScreen(), _landscape,
        extra: const []);
    await _expectScrollsTo(
        tester, find.textContaining('Episode 7 with a rather'));
  });

  testWidgets('landscape settings scrolls to the end', (tester) async {
    await _pump(tester, const SettingsScreen(), _landscape, extra: [
      audioHandlerProvider.overrideWithValue(_Handler()),
      updateProvider.overrideWith((ref) => _Updates()),
      reportPlaysProvider.overrideWith((ref) async => true),
    ]);
    await _expectScrollsTo(tester, find.text('Support Riffhouse'));
  });

  testWidgets('landscape downloads scrolls to the end', (tester) async {
    final tracks = [
      for (var i = 0; i < 12; i++)
        CachedTrack(
            id: i,
            jellyfinId: 'd$i',
            localPath: '/x/$i',
            sizeBytes: 1000,
            cachedAt: DateTime(2026)),
    ];
    await _pump(tester, const DownloadsScreen(), _landscape, extra: [
      cachedTracksProvider.overrideWith(() => _Cached(tracks)),
      tracksProvider.overrideWith(() => _Tracks()),
    ]);
    await _expectScrollsTo(tester, find.text('Clear All Downloads'));
  });

  testWidgets('landscape login: Connect button reachable', (tester) async {
    await _pump(tester, const LoginScreen(), _landscape);
    await tester.pump(const Duration(seconds: 3)); // entrance animations
    final connect = find.text('Connect');
    await tester.ensureVisible(connect);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(connect.hitTestable(), findsOneWidget);
  });

  for (final size in const [Size(1080, 2400), _landscape]) {
    testWidgets('downloads empty state visible at $size', (tester) async {
      await _pump(tester, const DownloadsScreen(), size, extra: [
        cachedTracksProvider.overrideWith(() => _Cached(const [])),
        tracksProvider.overrideWith(() => _Tracks()),
      ]);
      expect(tester.takeException(), isNull);
      expect(find.text('No downloads yet'), findsOneWidget);
      final y = tester.getCenter(find.text('No downloads yet')).dy;
      final h = size.height / _dpr;
      if (size.height > size.width) {
        // Centred in the space under the header, not at the top.
        expect(y, greaterThan(h * 0.4));
      }
    });
  }
}
