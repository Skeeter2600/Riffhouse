import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/podcast_episode.dart';
import '../offline/podcast_download_store.dart';
import 'auth_provider.dart';
import 'download_provider.dart';

class PodcastDownloadState {
  /// Fraction downloaded of each episode in flight, by guid.
  final Map<String, double> progress;
  final Set<String> downloading;

  /// Why the last download did not start (Wi-Fi only, limit), if it did not.
  final String? message;

  const PodcastDownloadState({
    this.progress = const {},
    this.downloading = const {},
    this.message,
  });
}

class PodcastDownloadNotifier extends Notifier<PodcastDownloadState> {
  final Map<String, CancelToken> _tokens = {};

  @override
  PodcastDownloadState build() => const PodcastDownloadState();

  void _set(String guid, double? p) {
    final progress = {...state.progress};
    final downloading = {...state.downloading};
    if (p == null) {
      progress.remove(guid);
      downloading.remove(guid);
    } else {
      progress[guid] = p;
      downloading.add(guid);
    }
    state = PodcastDownloadState(progress: progress, downloading: downloading);
  }

  Future<void> download(PodcastEpisode ep) async {
    final guid = ep.guid;
    if (state.downloading.contains(guid)) return;
    final settings = ref.read(downloadProvider);
    final blocked = await downloadBlockedReason(
      wifiOnly: settings.wifiOnly,
      storageLimitBytes: settings.storageLimitBytes,
      cache: ref.read(cacheServiceProvider),
    );
    if (blocked != null) {
      state = PodcastDownloadState(
          progress: state.progress,
          downloading: state.downloading,
          message: blocked);
      return;
    }
    final token = CancelToken();
    _tokens[guid] = token;
    _set(guid, 0);
    try {
      await PodcastDownloadStore.instance.download(ep,
          cancelToken: token, onProgress: (p) => _set(guid, p));
    } catch (_) {
      // Cancelled or failed: the partial file is kept so a retry resumes.
    } finally {
      _tokens.remove(guid);
      _set(guid, null);
    }
  }

  void cancel(String guid) => _tokens[guid]?.cancel();

  Future<void> delete(String guid) => PodcastDownloadStore.instance.delete(guid);
}

final podcastDownloadProvider =
    NotifierProvider<PodcastDownloadNotifier, PodcastDownloadState>(
        PodcastDownloadNotifier.new);
