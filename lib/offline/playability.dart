import '../models/jellyfin_models.dart';
import 'download_registry.dart';
import 'podcast_download_store.dart';

/// The single rule behind "if you can tap it, it plays".
class Playability {
  static late Playability instance;

  static const _podcastPrefix = 'podcast_';

  final bool Function() serverReachable;
  final bool Function() internetAvailable;
  final bool Function(String trackId) isTrackDownloaded;
  final bool Function(String guid) isEpisodeDownloaded;

  Playability({
    required this.serverReachable,
    required this.internetAvailable,
    required this.isTrackDownloaded,
    required this.isEpisodeDownloaded,
  });

  bool get offline => !serverReachable();

  bool canPlay(JellyfinTrack t) {
    if (t.id.startsWith(_podcastPrefix)) {
      return isEpisodeDownloaded(t.id.substring(_podcastPrefix.length)) ||
          internetAvailable();
    }
    return serverReachable() || isTrackDownloaded(t.id);
  }

  List<JellyfinTrack> filter(Iterable<JellyfinTrack> tracks) =>
      tracks.where(canPlay).toList();
}

/// Builds the app's [Playability] from live connectivity readers. The one
/// place that decides how downloads are looked up.
Playability buildPlayability({
  required bool Function() serverReachable,
  required bool Function() internetAvailable,
}) =>
    Playability(
      serverReachable: serverReachable,
      internetAvailable: internetAvailable,
      isTrackDownloaded: (id) =>
          DownloadRegistry.instance.isTrackDownloaded(id),
      isEpisodeDownloaded: (guid) =>
          PodcastDownloadStore.instance.isDownloaded(guid),
    );
