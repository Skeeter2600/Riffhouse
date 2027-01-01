import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../database/app_database.dart';
import '../models/daily_mix_config.dart';
import '../models/jellyfin_models.dart';
import '../models/podcast_episode.dart';
import '../models/podcast_feed.dart';
import '../offline/download_registry.dart';
import '../offline/pending_change_sync.dart';
import '../offline/playability.dart';
import 'jellyfin_service.dart';
import 'listening_taste.dart';
import 'play_reporter.dart';
import 'podcast_service.dart';
import 'local_cover_store.dart';

/// Manages playlist synchronisation and smart mix generation using Drift.
class PlaylistService {
  final AppDatabase db;
  MusicService musicService;

  static const _dailyMixConfigKey = 'daily_mix_config_v1';
  static const _genreStatsKey = 'genre_playback_stats';
  /// Where older versions kept play timestamps; imported into the plays log.
  static const _playTimestampsKey = 'track_play_timestamps_v1';

  /// "Lately": Heavy Rotation and the frequently-played picks only count
  /// listens from this far back, so songs drop out once you stop playing
  /// them.
  static const rotationWindow = Duration(days: 21);

  /// Listens within [rotationWindow] that make a track "heavy" in mixes.
  static const heavyRecentPlays = 2;

  PlaylistService(this.db, this.musicService);

  // ---------------------------------------------------------------------------
  // Sync
  // ---------------------------------------------------------------------------

  /// Fetches all playlists from the Jellyfin server and upserts them locally.
  Future<void> syncPlaylists() async {
    final serverPlaylists = await musicService.getPlaylists();

    for (final playlist in serverPlaylists) {
      await db.upsertServerPlaylist(playlist.id, playlist.name);
    }
  }

  // ---------------------------------------------------------------------------
  // Smart mix (25 / 25 / 50 curation)
  // ---------------------------------------------------------------------------

  /// Generates a smart mix using the 25/25/50 curation algorithm.
  ///
  /// The [libraryTracks] list is the full set of tracks to pick from.
  /// Optional [genreFilter] and [artistFilter] narrow the candidate pool.
  /// Returns up to [count] tracks (default 30).
  ///
  /// Distribution:
  /// - 25% from **heavy** tracks (played [heavyRecentPlays]+ times within
  ///   [rotationWindow])
  /// - 25% from **low** tracks (played before, but not heavy lately)
  /// - 50% from **unplayed** tracks (never played)
  ///
  /// Within each group, songs (or, for unplayed ones, artists) you play
  /// together with what you play lately are likelier, skipped songs less so.
  Future<List<JellyfinTrack>> getSmartMix({
    List<String>? genreFilter,
    String? artistFilter,
    int count = 30,
    required List<JellyfinTrack> libraryTracks,
  }) async {
    // Apply optional genre / artist filters.
    final candidates = libraryTracks.where((track) {
      if (genreFilter != null && genreFilter.isNotEmpty) {
        final hasGenre = track.genres.any(
          (g) => genreFilter.any(
            (f) => g.toLowerCase().contains(f.toLowerCase()),
          ),
        );
        if (!hasGenre) return false;
      }
      if (artistFilter != null && artistFilter.isNotEmpty) {
        final hasArtist = track.artists.any(
          (a) => a.toLowerCase().contains(artistFilter.toLowerCase()),
        ) || track.albumArtist.toLowerCase().contains(artistFilter.toLowerCase());
        if (!hasArtist) return false;
      }
      return true;
    }).toList();

    // Load all playback records from database.
    final allRecords = await db.getAllPlaybackRecords();
    final recordMap = <String, PlaybackRecord>{
      for (final r in allRecords) r.jellyfinId: r,
    };
    final recent = await getRecentPlayCounts();

    // Bucket the candidates.
    final heavy = <JellyfinTrack>[]; // in rotation lately
    final low = <JellyfinTrack>[]; // played before, not lately
    final unplayed = <JellyfinTrack>[]; // never played

    for (final track in candidates) {
      final record = recordMap[track.id];
      final playCount = record?.playCount ?? 0;

      if ((recent[track.id] ?? 0) >= heavyRecentPlays) {
        heavy.add(track);
      } else if (playCount >= 1) {
        low.add(track);
      } else {
        unplayed.add(track);
      }
    }

    // Shuffle each bucket independently.
    final rng = Random();
    final taste = ListeningTaste.from(await db.getAllPlays(), allRecords);
    final links = taste.linkCounts(recent.keys);
    final artistLinks = _linksPerArtist(links, libraryTracks);
    double weight(JellyfinTrack t) =>
        (1 +
            2 * linkStrength(links[t.id]) +
            linkStrength(artistLinks[_mainArtist(t)])) *
        (1 - 0.75 * taste.skipRate(t.id));
    final heavyPicks = weightedShuffle(heavy, weight, rng);
    final lowPicks = weightedShuffle(low, weight, rng);
    final unplayedPicks = weightedShuffle(unplayed, weight, rng);

    // Calculate pick counts (floor to avoid exceeding [count]).
    final heavyCount = (count * 0.25).floor();
    final lowCount = (count * 0.25).floor();
    final unplayedCount = count - heavyCount - lowCount;

    final result = <JellyfinTrack>[
      ...heavyPicks.take(heavyCount),
      ...lowPicks.take(lowCount),
      ...unplayedPicks.take(unplayedCount),
    ];

    // If we are short (some buckets were smaller than quota), pad with
    // whatever is left across the other buckets.
    if (result.length < count) {
      final used = result.map((t) => t.id).toSet();
      final remaining = candidates
          .where((t) => !used.contains(t.id))
          .toList()
        ..shuffle(rng);
      result.addAll(remaining.take(count - result.length));
    }

    // Final shuffle for variety.
    result.shuffle(rng);
    return result;
  }

  static String _mainArtist(JellyfinTrack t) =>
      (t.artists.firstOrNull ?? t.albumArtist).toLowerCase().trim();

  /// Adds up [links] (per track id) for each artist in [tracks].
  static Map<String, int> _linksPerArtist(
      Map<String, int> links, Iterable<JellyfinTrack> tracks) {
    final result = <String, int>{};
    for (final t in tracks) {
      final n = links[t.id];
      if (n == null) continue;
      result.update(_mainArtist(t), (v) => v + n, ifAbsent: () => n);
    }
    return result;
  }

  /// A radio for [artist]: a third their own songs, the rest by the artists
  /// in the library most like them (shared genres, and songs you play
  /// together), at most [maxPerSimilarArtist] each.
  ///
  /// Short of similar artists, more of their own songs fill in. Unrelated
  /// songs never do, so it can hold fewer than [count].
  Future<List<JellyfinTrack>> getArtistRadio({
    required String artist,
    required List<JellyfinTrack> libraryTracks,
    int count = 30,
    int maxPerSimilarArtist = 3,
  }) async {
    final name = artist.toLowerCase().trim();
    bool isOwn(JellyfinTrack t) =>
        t.albumArtist.toLowerCase().trim() == name ||
        t.artists.any((a) => a.toLowerCase().trim() == name);

    final own = <JellyfinTrack>[];
    final others = <String, List<JellyfinTrack>>{};
    for (final t in libraryTracks) {
      if (isOwn(t)) {
        own.add(t);
      } else if (_mainArtist(t).isNotEmpty) {
        (others[_mainArtist(t)] ??= []).add(t);
      }
    }
    if (own.isEmpty) return [];

    final rng = Random();
    final taste = ListeningTaste.from(
        await db.getAllPlays(), await db.getAllPlaybackRecords());
    final links = taste.linkCounts(own.map((t) => t.id));
    final artistLinks = _linksPerArtist(links, libraryTracks);
    double weight(JellyfinTrack t) =>
        (1 + 2 * linkStrength(links[t.id])) *
        (1 - 0.75 * taste.skipRate(t.id));

    // Share of an artist's songs in each genre.
    Map<String, double> genresOf(List<JellyfinTrack> tracks) {
      final result = <String, double>{};
      for (final t in tracks) {
        for (final g in t.genres.map((g) => g.toLowerCase().trim()).toSet()) {
          if (g.isEmpty) continue;
          result[g] = (result[g] ?? 0) + 1 / tracks.length;
        }
      }
      return result;
    }

    final ownGenres = genresOf(own);
    final genres = {for (final e in others.entries) e.key: genresOf(e.value)};
    final artistsWith = <String, int>{};
    for (final g in [ownGenres, ...genres.values].expand((m) => m.keys)) {
      artistsWith[g] = (artistsWith[g] ?? 0) + 1;
    }
    // A genre few artists have says more than one nearly all of them have.
    double rarity(String g) => log(1 + (others.length + 1) / artistsWith[g]!);
    double dot(Map<String, double> a, Map<String, double> b) => a.entries.fold(
        0, (sum, e) => sum + e.value * (b[e.key] ?? 0) * pow(rarity(e.key), 2));
    double alike(Map<String, double> a, Map<String, double> b) {
      final size = sqrt(dot(a, a) * dot(b, b));
      return size == 0 ? 0 : dot(a, b) / size;
    }

    final scores = {
      for (final a in others.keys)
        a: alike(ownGenres, genres[a]!) + linkStrength(artistLinks[a]),
    };
    final closest = (scores.keys.where((a) => scores[a]! > 0).toList()
          ..shuffle(rng) // Ties come in a different order each time.
          ..sort((a, b) => scores[b]!.compareTo(scores[a]!)))
        .take(20);

    final similar = weightedShuffle(
      [
        for (final a in closest)
          ...weightedShuffle(others[a]!, weight, rng).take(maxPerSimilarArtist),
      ],
      (t) => pow(scores[_mainArtist(t)]!, 2) * weight(t),
      rng,
    ).take(count - min(own.length, (count / 3).round())).toList();
    final ownPicks =
        weightedShuffle(own, weight, rng).take(count - similar.length).toList();

    // Start with the artist and come back to them every third song, without
    // two songs in a row by the same similar artist where possible.
    final result = <JellyfinTrack>[];
    while (ownPicks.isNotEmpty || similar.isNotEmpty) {
      if (similar.isEmpty || (ownPicks.isNotEmpty && result.length % 3 == 0)) {
        result.add(ownPicks.removeAt(0));
      } else {
        final last = result.isEmpty ? '' : _mainArtist(result.last);
        final next = similar.indexWhere((t) => _mainArtist(t) != last);
        result.add(similar.removeAt(max(0, next)));
      }
    }
    return result;
  }

  /// Generates a Heavy Rotation mix: the tracks you have played most within
  /// [rotationWindow], shuffled for variety. It can hold fewer than [count]
  /// tracks: it is not padded with songs you have not played lately, unless
  /// nothing was played lately at all.
  Future<List<JellyfinTrack>> getHeavyRotation({
    int count = 30,
    required List<JellyfinTrack> libraryTracks,
  }) async {
    final allRecords = await db.getAllPlaybackRecords();
    final recordMap = <String, PlaybackRecord>{
      for (final r in allRecords) r.jellyfinId: r,
    };
    final recent = await getRecentPlayCounts();
    int allTime(JellyfinTrack t) => recordMap[t.id]?.playCount ?? 0;

    // Only what you have played within the rotation window, most listens
    // first (all-time plays break ties). Songs you stop playing fall out.
    final playedLately =
        libraryTracks.where((t) => (recent[t.id] ?? 0) > 0).toList()
          ..sort((a, b) {
            final byRecent = recent[b.id]!.compareTo(recent[a.id]!);
            return byRecent != 0 ? byRecent : allTime(b).compareTo(allTime(a));
          });

    final result = playedLately.take(count).toList();

    // Nothing played lately (say, a fresh install): all-time favourites
    // rather than an empty mix.
    if (result.isEmpty) {
      result.addAll((libraryTracks.where((t) => allTime(t) > 0).toList()
            ..sort((a, b) => allTime(b).compareTo(allTime(a))))
          .take(count));
    }

    // Still nothing at all: random tracks, as before.
    if (result.isEmpty) {
      final rng = Random();
      final remaining = libraryTracks
          .where((t) => !result.contains(t))
          .toList()
        ..shuffle(rng);
      result.addAll(remaining.take(count - result.length));
    }

    result.shuffle();
    return result;
  }

  /// Generates an Undiscovered mix (random selection of unplayed tracks).
  Future<List<JellyfinTrack>> getUndiscovered({
    int count = 30,
    required List<JellyfinTrack> libraryTracks,
  }) async {
    final allRecords = await db.getAllPlaybackRecords();
    final recordMap = <String, PlaybackRecord>{
      for (final r in allRecords) r.jellyfinId: r,
    };

    final unplayed = libraryTracks.where((t) {
      final rec = recordMap[t.id];
      return rec == null || rec.playCount == 0;
    }).toList();

    final rng = Random();
    unplayed.shuffle(rng);

    final result = unplayed.take(count).toList();

    // Pad if library has fewer than count unplayed tracks
    if (result.length < count) {
      final remaining = libraryTracks
          .where((t) => !result.contains(t))
          .toList()
        ..shuffle(rng);
      result.addAll(remaining.take(count - result.length));
    }

    result.shuffle(rng);
    return result;
  }

  // ---------------------------------------------------------------------------
  // Custom Daily Mix / Daily Drive
  // ---------------------------------------------------------------------------

  Future<DailyMixConfig> getDailyMixConfig() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString(_dailyMixConfigKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
        return DailyMixConfig.fromJson(decoded);
      }
    } catch (_) {
      // Ignore error
    }
    return DailyMixConfig.defaultConfig();
  }

  Future<void> saveDailyMixConfig(DailyMixConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_dailyMixConfigKey, jsonEncode(config.toJson()));
  }

  Future<void> resetDailyMixConfig() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_dailyMixConfigKey);
  }

  /// Removes [feedId] from any specific podcast slots in DailyMixConfig.
  /// If a slot has no remaining podcast feeds, that slot is deleted.
  Future<void> removePodcastFromDailyMixConfig(String feedId) async {
    final currentConfig = await getDailyMixConfig();
    final updatedSlots = <DailyMixSlotConfig>[];
    bool changed = false;

    for (final slot in currentConfig.slots) {
      if (slot.slotType == DailyMixSlotType.podcast &&
          slot.podcastSelectionType == PodcastSelectionType.specific) {
        if (slot.podcastFeedIds.contains(feedId)) {
          changed = true;
          final remainingFeeds = slot.podcastFeedIds.where((id) => id != feedId).toList();
          if (remainingFeeds.isNotEmpty) {
            // Keep slot with remaining feeds
            updatedSlots.add(slot.copyWith(podcastFeedIds: remainingFeeds));
          } else {
            // Drop this slot entirely because all of its feeds were removed
            continue;
          }
        } else {
          updatedSlots.add(slot);
        }
      } else {
        updatedSlots.add(slot);
      }
    }

    if (changed) {
      final newConfig = currentConfig.copyWith(slots: updatedSlots);
      await saveDailyMixConfig(newConfig);
    }
  }

  /// Generates the Daily Drive / Mix based on the user's custom configuration.
  Future<List<JellyfinTrack>> getDailyDrive({
    required List<JellyfinTrack> libraryTracks,
    required PodcastService podcastService,
    DailyMixConfig? customConfig,
    void Function()? onIncomplete,
    bool Function(JellyfinTrack)? canPlay,
    bool offline = false,
    List<String> Function(String playlistId)? offlinePlaylistTrackIds,
  }) async {
    final config = customConfig ?? await getDailyMixConfig();
    return generateCustomDailyMix(
      config: config,
      libraryTracks: libraryTracks,
      podcastService: podcastService,
      onIncomplete: onIncomplete,
      canPlay: canPlay,
      offline: offline,
      offlinePlaylistTrackIds: offlinePlaylistTrackIds,
    );
  }

  /// Evaluates each slot in [config] and builds a personalized queue.
  ///
  /// [onIncomplete] is called when a slot's source (podcast feed or playlist)
  /// failed to load, so callers can avoid caching a degraded mix.
  ///
  /// When [canPlay] is given, only playable tracks end up in the result. When
  /// [offline] is also true, playlist slots come from [offlinePlaylistTrackIds]
  /// (never the server) and [onIncomplete] is never called: an offline mix is
  /// complete by definition.
  Future<List<JellyfinTrack>> generateCustomDailyMix({
    required DailyMixConfig config,
    required List<JellyfinTrack> libraryTracks,
    required PodcastService podcastService,
    void Function()? onIncomplete,
    bool Function(JellyfinTrack)? canPlay,
    bool offline = false,
    List<String> Function(String playlistId)? offlinePlaylistTrackIds,
  }) async {
    final useOfflineSources = canPlay != null && offline;
    if (useOfflineSources) onIncomplete = null;
    if (canPlay != null) {
      libraryTracks = libraryTracks.where(canPlay).toList();
    }
    final result = <JellyfinTrack>[];
    final usedTrackIds = <String>{};
    final usedEpisodeGuids = <String>{};
    final rng = Random();

    // Load playback records for music selections
    final allRecords = await db.getAllPlaybackRecords();
    final recordMap = <String, PlaybackRecord>{
      for (final r in allRecords) r.jellyfinId: r,
    };

    // Load subscribed feeds once
    List<PodcastFeed> subscribedFeeds = [];
    try {
      subscribedFeeds = await podcastService.getSubscribedFeeds();
    } catch (_) {
      onIncomplete?.call();
    }

    Set<String> listenedGuids = {};
    try {
      listenedGuids = await podcastService.getListenedEpisodes();
    } catch (_) {}

    // Cache of fetched episodes by feed to avoid duplicate network calls
    final feedEpisodesCache = <String, List<PodcastEpisode>>{};

    Future<List<PodcastEpisode>> getEpisodesForFeed(PodcastFeed feed) async {
      if (feedEpisodesCache.containsKey(feed.id)) {
        return feedEpisodesCache[feed.id]!;
      }
      try {
        final eps = await podcastService.fetchEpisodes(feed);
        // The service swallows network errors and returns an empty list.
        if (eps.isEmpty) onIncomplete?.call();
        feedEpisodesCache[feed.id] = eps;
        return eps;
      } catch (_) {
        onIncomplete?.call();
        return [];
      }
    }

    for (final slot in config.slots) {
      if (slot.slotType == DailyMixSlotType.podcast) {
        // --- Process Podcast Slot ---
        List<PodcastFeed> candidateFeeds = [];
        if (slot.podcastSelectionType == PodcastSelectionType.specific) {
          if (slot.podcastFeedIds.isNotEmpty) {
            candidateFeeds = subscribedFeeds
                .where((f) => slot.podcastFeedIds.contains(f.id))
                .toList();
          }
        } else if (slot.podcastSelectionType == PodcastSelectionType.news) {
          candidateFeeds = subscribedFeeds
              .where((f) =>
                  f.category.toLowerCase() == 'news' ||
                  f.id == 'up_first' ||
                  f.id == 'marketplace')
              .toList();
        } else if (slot.podcastSelectionType == PodcastSelectionType.nonNews) {
          candidateFeeds = subscribedFeeds
              .where((f) =>
                  f.category.toLowerCase() != 'news' &&
                  f.id != 'up_first' &&
                  f.id != 'marketplace')
              .toList();
        } else {
          candidateFeeds = List.from(subscribedFeeds);
        }

        // A slot pinned to specific feeds stays empty if none are subscribed,
        // rather than substituting an unrelated show.
        if (candidateFeeds.isEmpty &&
            subscribedFeeds.isNotEmpty &&
            slot.podcastSelectionType != PodcastSelectionType.specific) {
          candidateFeeds = List.from(subscribedFeeds);
        }

        if (candidateFeeds.isNotEmpty) {
          // Shuffle candidate feeds so if multiple were selected, one is picked randomly
          final shuffledFeeds = List<PodcastFeed>.from(candidateFeeds)..shuffle(rng);
          int episodesAdded = 0;

          for (final feed in shuffledFeeds) {
            if (episodesAdded >= slot.podcastCount) break;

            final episodes = await getEpisodesForFeed(feed);
            if (episodes.isEmpty) continue;

            final sortedEps = List<PodcastEpisode>.from(episodes)
              ..sort((a, b) => b.pubDate.compareTo(a.pubDate));

            for (final ep in sortedEps) {
              if (episodesAdded >= slot.podcastCount) break;
              if (usedEpisodeGuids.contains(ep.guid)) continue;

              final isListened = listenedGuids.contains(ep.guid);
              if (slot.episodeSelection == EpisodeSelectionMode.latestUnheard && isListened) {
                continue;
              }

              final epTrack = ep.toJellyfinTrack();
              if (canPlay != null && !canPlay(epTrack)) continue;

              usedEpisodeGuids.add(ep.guid);
              result.add(epTrack);
              episodesAdded++;
            }
          }
        }
      } else {
        // --- Process Music Slot ---
        final count = slot.isCountRange
            ? (slot.minCount + rng.nextInt(max(1, slot.maxCount - slot.minCount + 1)))
            : slot.fixedCount;

        if (count <= 0) continue;

        List<JellyfinTrack> candidatePool = [];

        switch (slot.musicSourceType) {
          case MusicSourceType.frequentlyPlayed:
            candidatePool = await getFrequentlyPlayedTracks(
              libraryTracks: libraryTracks,
              count: count,
            );
            break;

          case MusicSourceType.recentlyPlayed:
            final recent = libraryTracks.where((t) {
              final rec = recordMap[t.id];
              return rec != null && rec.playCount > 0;
            }).toList();
            recent.sort((a, b) {
              final dateA = recordMap[a.id]?.lastPlayedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
              final dateB = recordMap[b.id]?.lastPlayedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
              return dateB.compareTo(dateA);
            });
            candidatePool = recent;
            break;

          case MusicSourceType.undiscovered:
            final unplayed = libraryTracks.where((t) {
              final rec = recordMap[t.id];
              return rec == null || rec.playCount == 0;
            }).toList()..shuffle(rng);
            candidatePool = unplayed;
            break;

          case MusicSourceType.smartMix:
            candidatePool = await getSmartMix(
              count: count * 2,
              libraryTracks: libraryTracks,
            );
            break;

          case MusicSourceType.genre:
            if (slot.selectedGenres.isNotEmpty) {
              candidatePool = libraryTracks.where((t) {
                return t.genres.any((g) => slot.selectedGenres.any(
                    (sg) => g.toLowerCase().contains(sg.toLowerCase())));
              }).toList()..shuffle(rng);
            } else {
              candidatePool = List.from(libraryTracks)..shuffle(rng);
            }
            break;

          case MusicSourceType.playlist:
            if (slot.selectedPlaylistIds.isNotEmpty) {
              final playlistTracks = <JellyfinTrack>[];
              final byId = {for (final t in libraryTracks) t.id: t};
              for (final pid in slot.selectedPlaylistIds) {
                if (useOfflineSources) {
                  final ids = offlinePlaylistTrackIds?.call(pid) ?? const [];
                  playlistTracks.addAll(
                      ids.map((id) => byId[id]).whereType<JellyfinTrack>());
                  continue;
                }
                try {
                  final tracks = await musicService.getPlaylistTracks(pid);
                  // The service swallows network errors and returns an empty list.
                  if (tracks.isEmpty) onIncomplete?.call();
                  playlistTracks.addAll(tracks);
                } catch (_) {
                  onIncomplete?.call();
                }
              }
              candidatePool = playlistTracks..shuffle(rng);
            }
            break;

          case MusicSourceType.artist:
            if (slot.selectedArtistIds.isNotEmpty) {
              candidatePool = libraryTracks.where((t) {
                return t.artists.any((a) => slot.selectedArtistIds.any(
                    (sa) => a.toLowerCase().contains(sa.toLowerCase())));
              }).toList()..shuffle(rng);
            }
            break;
        }

        // Deduplicate against tracks already added
        final available = candidatePool.where((t) => !usedTrackIds.contains(t.id)).toList();
        final picked = available.take(count).toList();

        for (final t in picked) {
          usedTrackIds.add(t.id);
          result.add(t);
        }

        // If not enough unique candidates, pad from remaining library tracks.
        // Slots tied to an explicit playlist/genre/artist are left short
        // instead, so unrelated tracks never appear in them.
        final isExplicitSource = slot.musicSourceType == MusicSourceType.playlist ||
            slot.musicSourceType == MusicSourceType.genre ||
            slot.musicSourceType == MusicSourceType.artist;
        if (picked.length < count && !isExplicitSource) {
          final remaining = libraryTracks
              .where((t) => !usedTrackIds.contains(t.id))
              .toList()..shuffle(rng);
          final needed = count - picked.length;
          for (final t in remaining.take(needed)) {
            usedTrackIds.add(t.id);
            result.add(t);
          }
        }
      }
    }

    return canPlay == null ? result : result.where(canPlay).toList();
  }

  // ---------------------------------------------------------------------------
  // Genre Listen Recording & Affinity
  // ---------------------------------------------------------------------------

  Future<void> _recordGenrePlays(List<String> genres) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString(_genreStatsKey);
      final Map<String, dynamic> stats = jsonStr != null ? jsonDecode(jsonStr) : {};

      final nowMs = DateTime.now().millisecondsSinceEpoch;
      for (final genre in genres) {
        final clean = genre.trim();
        if (clean.isEmpty) continue;

        final current = stats[clean] as Map<String, dynamic>? ?? {
          'count': 0,
          'lastPlayedAt': 0,
        };
        final currentCount = (current['count'] as int?) ?? 0;
        stats[clean] = {
          'count': currentCount + 1,
          'lastPlayedAt': nowMs,
        };
      }

      await prefs.setString(_genreStatsKey, jsonEncode(stats));
    } catch (_) {
      // Ignore error
    }
  }

  /// Returns user's top listened genres sorted by play count descending.
  Future<List<String>> getTopListenedGenres({int limit = 10}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString(_genreStatsKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final Map<String, dynamic> stats = jsonDecode(jsonStr);
        final entries = stats.entries.toList();
        entries.sort((a, b) {
          final countA = (a.value['count'] as int?) ?? 0;
          final countB = (b.value['count'] as int?) ?? 0;
          return countB.compareTo(countA);
        });
        return entries.map((e) => e.key).take(limit).toList();
      }
    } catch (_) {
      // Ignore error
    }
    return [];
  }

  /// Returns user's recently listened genres.
  Future<List<String>> getRecentlyListenedGenres({int limit = 10}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString(_genreStatsKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final Map<String, dynamic> stats = jsonDecode(jsonStr);
        final entries = stats.entries.toList();
        entries.sort((a, b) {
          final timeA = (a.value['lastPlayedAt'] as int?) ?? 0;
          final timeB = (b.value['lastPlayedAt'] as int?) ?? 0;
          return timeB.compareTo(timeA);
        });
        return entries.map((e) => e.key).take(limit).toList();
      }
    } catch (_) {
      // Ignore error
    }
    return [];
  }

  // ---------------------------------------------------------------------------
  // Server playlist management
  // ---------------------------------------------------------------------------

  bool get _offline => Playability.instance.offline;

  /// Creates a new playlist on the server and saves it locally.
  ///
  /// While the server is unreachable the playlist is made on this device
  /// only, with a `local_` id, kept as a downloaded playlist and queued to be
  /// created on the server later.
  ///
  /// Returns the new playlist's ID, or `null` on failure.
  Future<String?> createPlaylistOnServer(
    String name,
    List<String> trackIds,
  ) async {
    if (_offline) {
      final id = '${PendingChangeSync.localPrefix}${const Uuid().v4()}';
      final registry = DownloadRegistry.instance;
      await db.transaction(() async {
        await registry.storePlaylistTrackIds(id, name, trackIds);
        await db.addPendingChange(PendingChangeSync.createPlaylist,
            {'localId': id, 'name': name, 'trackIds': trackIds},
            owner: MusicService.ownerOf(musicService));
      });
      await registry.pinTracks(trackIds);
      await registry.setSets(
          playlists: {...registry.downloadedPlaylistIds, id});
      return id;
    }

    final newId = await musicService.createPlaylist(name, trackIds);
    if (newId == null) return null;

    final existing = await db.getLocalPlaylist(newId);
    await db.upsertLocalPlaylist(LocalPlaylistsCompanion(
      id: existing != null ? Value(existing.id) : const Value.absent(),
      jellyfinId: Value(newId),
      name: Value(name),
      trackIdsJson: Value(jsonEncode(trackIds)),
      lastSyncedAt: Value(DateTime.now()),
    ));

    return newId;
  }

  /// Adds a track to a playlist on the server and updates the stored list.
  ///
  /// Offline, for a playlist that only exists on this device, or while
  /// earlier edits of it still wait, the change is made locally and queued
  /// (the track is pinned so it stays downloaded).
  Future<bool> addTrackToPlaylist(String playlistId, String trackId) async {
    playlistId = PendingChangeSync.serverIdFor(playlistId);
    if (await _queueEdit(PendingChangeSync.addTrack, playlistId, trackId)) {
      await DownloadRegistry.instance.pinTracks([trackId]);
      return true;
    }
    final success = await musicService.addTrackToPlaylist(playlistId, trackId);
    if (success) await _addToStoredList(playlistId, trackId);
    return success;
  }

  /// Removes a track from a playlist on the server and updates the stored
  /// list. Queued like [addTrackToPlaylist].
  Future<bool> removeTrackFromPlaylist(String playlistId, String trackId) async {
    playlistId = PendingChangeSync.serverIdFor(playlistId);
    if (await _queueEdit(PendingChangeSync.removeTrack, playlistId, trackId)) {
      return true;
    }
    final success =
        await musicService.removeTrackFromPlaylist(playlistId, trackId);
    if (success) await _removeFromStoredList(playlistId, trackId);
    return success;
  }

  /// Applies an edit locally and queues it, if it cannot be sent right now.
  /// Edits of a playlist with queued changes are queued too, so the server
  /// receives them in order. Returns whether it was queued.
  Future<bool> _queueEdit(
      String kind, String playlistId, String trackId) async {
    final offline = _offline;
    if (!offline &&
        !playlistId.startsWith(PendingChangeSync.localPrefix) &&
        !(await PendingChangeSync.pendingPlaylistIds(
                db, MusicService.ownerOf(musicService)))
            .contains(playlistId)) {
      return false;
    }
    await db.transaction(() async {
      kind == PendingChangeSync.addTrack
          ? await _addToStoredList(playlistId, trackId)
          : await _removeFromStoredList(playlistId, trackId);
      await db.addPendingChange(
          kind, {'playlistId': playlistId, 'trackId': trackId},
          owner: MusicService.ownerOf(musicService));
    });
    if (!offline) unawaited(PendingChangeSync.flush(musicService, db));
    return true;
  }

  Future<void> _addToStoredList(String playlistId, String trackId) =>
      _editStoredList(
          playlistId, (ids) => ids.contains(trackId) ? ids : [...ids, trackId]);

  Future<void> _removeFromStoredList(String playlistId, String trackId) =>
      _editStoredList(
          playlistId, (ids) => ids.where((id) => id != trackId).toList());

  /// Rewrites the stored track list of [playlistId], if it has one, through
  /// the registry so downloads see the change at once.
  Future<void> _editStoredList(
      String playlistId, List<String> Function(List<String>) edit) async {
    final existing = await db.getLocalPlaylist(playlistId);
    if (existing == null) return;
    List<String> ids = [];
    try {
      ids = List<String>.from(jsonDecode(existing.trackIdsJson) as List);
    } catch (_) {}
    await DownloadRegistry.instance
        .storePlaylistTrackIds(playlistId, existing.name, edit(ids));
  }

  /// Deletes a playlist from the server and local database. A playlist made
  /// offline and not sent yet is only forgotten locally.
  Future<bool> deletePlaylist(String playlistId) async {
    playlistId = PendingChangeSync.serverIdFor(playlistId);
    if (playlistId.startsWith(PendingChangeSync.localPrefix)) {
      await PendingChangeSync.discardLocalPlaylist(db, playlistId);
      await LocalCoverStore.remove(musicService, playlistId);
      return true;
    }
    final success = await musicService.deletePlaylist(playlistId);
    if (success) {
      await db.deleteLocalPlaylist(playlistId);
      await LocalCoverStore.remove(musicService, playlistId);
    }
    return success;
  }

  /// Uploads custom album art for a playlist, updating the cache.
  ///
  /// On servers that cannot store a custom cover it is saved on this device
  /// instead, where only this install shows it.
  Future<bool> uploadPlaylistImage(String playlistId, List<int> imageBytes, String mimeType) async {
    if (!musicService.supportsCustomCovers) {
      return LocalCoverStore.save(musicService, playlistId, imageBytes);
    }
    return musicService.uploadItemImage(playlistId, imageBytes, mimeType);
  }

  // ---------------------------------------------------------------------------
  // Playback recording
  // ---------------------------------------------------------------------------

  /// Records a play event for [jellyfinId], incrementing playCount and tracking genre and timestamp statistics.
  Future<void> recordPlay(String jellyfinId) async {
    await db.incrementPlayCount(jellyfinId);

    // Let the server know too (queued and sent later if it is unreachable).
    unawaited(PlayReporter.report(musicService, jellyfinId, DateTime.now()));

    // Log the listen itself, so "lately" can be worked out from real dates.
    await importLegacyPlayTimestamps();
    await db.addPlay(jellyfinId, DateTime.now());

    try {
      final local = await db.getLocalTrack(jellyfinId);
      if (local != null) {
        List<String> genres = [];
        try {
          genres = List<String>.from(jsonDecode(local.genresJson));
        } catch (_) {}
        if (genres.isNotEmpty) {
          await _recordGenrePlays(genres);
        }
      }
    } catch (_) {
      // Ignore error
    }
  }

  /// Listens per track in the last [window] (default [rotationWindow]),
  /// from the plays log.
  Future<Map<String, int>> getRecentPlayCounts(
      {Duration window = rotationWindow}) async {
    await importLegacyPlayTimestamps();
    return db.playCountsSince(DateTime.now().subtract(window));
  }

  Future<void>? _legacyImport;

  /// Copies the play timestamps older versions kept in settings into the
  /// plays log. The settings copy is left alone (nothing writes to it any
  /// more) so no history is ever deleted. Safe to repeat: listens already
  /// logged are skipped, so a restored old backup is merged too.
  Future<void> importLegacyPlayTimestamps() =>
      _legacyImport ??= _importLegacyPlayTimestamps();

  Future<void> _importLegacyPlayTimestamps() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_playTimestampsKey);
      if (raw == null || raw.isEmpty) return;
      final history = jsonDecode(raw) as Map<String, dynamic>;
      await db.addPlays([
        for (final MapEntry(:key, :value) in history.entries)
          if (value is List)
            for (final ms in value.whereType<int>())
              (key, DateTime.fromMillisecondsSinceEpoch(ms)),
      ]);
    } catch (_) {
      // Left in place; the next start tries again.
      _legacyImport = null;
    }
  }

  /// Selects frequently played tracks from the last 3 weeks.
  ///
  /// - If [count] <= 25: randomly selects [count] tracks from the top 25 most played in last 3 weeks.
  /// - If [count] > 25: selects the top [count] songs in the last 3 weeks, shuffled in order.
  Future<List<JellyfinTrack>> getFrequentlyPlayedTracks({
    required List<JellyfinTrack> libraryTracks,
    required int count,
  }) async {
    final recentCounts = await getRecentPlayCounts();
    final rng = Random();

    // Only include tracks with plays in the last 3 weeks
    final playedInLast3Weeks = libraryTracks.where((t) {
      final c = recentCounts[t.id];
      return c != null && c > 0;
    }).toList();

    // Sort descending by play count in the last 3 weeks
    playedInLast3Weeks.sort((a, b) {
      final countA = recentCounts[a.id] ?? 0;
      final countB = recentCounts[b.id] ?? 0;
      return countB.compareTo(countA);
    });

    List<JellyfinTrack> picked;
    if (count <= 25) {
      // Random selection of count from the top 25
      final top25 = playedInLast3Weeks.take(25).toList();
      top25.shuffle(rng);
      picked = top25.take(count).toList();
    } else {
      // If count > 25, take the top count songs and shuffle in order
      final topX = playedInLast3Weeks.take(count).toList();
      topX.shuffle(rng);
      picked = topX;
    }

    // If there aren't enough played tracks in the last 3 weeks, pad with other library tracks
    if (picked.length < count) {
      final usedIds = picked.map((t) => t.id).toSet();
      final remaining = libraryTracks.where((t) => !usedIds.contains(t.id)).toList()..shuffle(rng);
      picked.addAll(remaining.take(count - picked.length));
    }

    return picked;
  }

  /// Records that [jellyfinId] was skipped. If it had already [counted] as a
  /// play, that play is marked; otherwise its skipCount goes up.
  Future<void> recordSkip(String jellyfinId, {required bool counted}) async {
    if (!counted) return db.incrementSkipCount(jellyfinId);
    final play = await db.getLastPlay(jellyfinId);
    if (play != null) {
      await db.markPlaysSkipped([(jellyfinId, play.playedAt)]);
    }
  }

  /// Returns recommended tracks for a playlist or track continuation based on its current tracks.
  /// Looks across the whole library for similar feel (primarily genre matching)
  /// and enforces artist diversity so it avoids continuing with the same artist.
  ///
  /// Songs you have played next to these get a boost, but at least 40% of the
  /// picks are songs without that link, so new ones keep turning up.
  Future<List<JellyfinTrack>> getRecommendedTracksForPlaylist({
    required List<JellyfinTrack> playlistTracks,
    required List<JellyfinTrack> libraryTracks,
    Set<String> excludedTrackIds = const {},
    int count = 5,
  }) async {
    final playlistTrackIds = playlistTracks.map((t) => t.id).toSet();
    final allExcluded = {...playlistTrackIds, ...excludedTrackIds};

    final candidates = libraryTracks.where((t) => !allExcluded.contains(t.id)).toList();
    if (candidates.isEmpty) return [];

    final playlistArtists = <String>{};
    final playlistGenres = <String>{};

    // Primary seed is the most recent or active track
    final seedTrack = playlistTracks.isNotEmpty ? playlistTracks.last : null;
    final seedGenres = seedTrack?.genres.map((g) => g.toLowerCase().trim()).toSet() ?? {};

    for (final track in playlistTracks) {
      playlistArtists.addAll(track.artists.map((a) => a.toLowerCase().trim()));
      if (track.albumArtist.isNotEmpty) {
        playlistArtists.add(track.albumArtist.toLowerCase().trim());
      }
      playlistGenres.addAll(track.genres.map((g) => g.toLowerCase().trim()));
    }

    final rng = Random();

    if (playlistTracks.isEmpty) {
      final shuffled = List<JellyfinTrack>.from(candidates)..shuffle(rng);
      return shuffled.take(count).toList();
    }

    final taste = ListeningTaste.from(
        await db.getAllPlays(), await db.getAllPlaybackRecords());
    final seedLinks = taste.linkCounts([playlistTracks.last.id]);
    final playlistLinks = taste.linkCounts(playlistTrackIds);
    final artistLinks =
        _linksPerArtist(playlistLinks, [...playlistTracks, ...libraryTracks]);

    final scored = <({JellyfinTrack track, double score})>[];

    for (final track in candidates) {
      double score = 0;
      final trackGenres = track.genres.map((g) => g.toLowerCase().trim()).toSet();
      final trackArtists = track.artists.map((a) => a.toLowerCase().trim()).toSet();
      if (track.albumArtist.isNotEmpty) {
        trackArtists.add(track.albumArtist.toLowerCase().trim());
      }

      // Strongest signal for feel: genre matches against current seed track
      for (final g in trackGenres) {
        if (seedGenres.contains(g)) {
          score += 6.0;
        } else if (playlistGenres.contains(g)) {
          score += 3.0;
        }
      }

      // Very minor artist boost (max 1.0) so we don't fixate on the same artist
      for (final a in trackArtists) {
        if (playlistArtists.contains(a)) {
          score += 1.0;
          break;
        }
      }

      // Played next to the seed track or others here, up to as strong as the
      // matching genre; a little for other songs by artists played with them.
      score += max(6 * linkStrength(seedLinks[track.id]),
          3 * linkStrength(playlistLinks[track.id]));
      score += linkStrength(artistLinks[_mainArtist(track)]);
      score -= 4 * taste.skipRate(track.id);

      // Add random jitter (0.0 to 2.5) to explore the whole library with varied discoveries
      score += rng.nextDouble() * 2.5;

      scored.add((track: track, score: score));
    }

    scored.sort((a, b) => b.score.compareTo(a.score));

    // Enforce artist diversity: maximum 1 song per artist in the 5 recommendations
    final result = <JellyfinTrack>[];
    final selectedArtists = <String>{};
    bool isLinked(JellyfinTrack t) => playlistLinks.containsKey(t.id);
    final maxLinked = count - (count * 0.4).ceil();

    for (final item in scored) {
      final primaryArtist = _mainArtist(item.track);
      if (primaryArtist.isNotEmpty && selectedArtists.contains(primaryArtist)) {
        continue; // Skip duplicate artist in this continuation batch
      }
      if (isLinked(item.track) && result.where(isLinked).length >= maxLinked) {
        continue;
      }
      result.add(item.track);
      if (primaryArtist.isNotEmpty) {
        selectedArtists.add(primaryArtist);
      }
      if (result.length >= count) break;
    }

    // If the filters left us with fewer than count, fill with remaining
    // scored tracks, ones without a link first.
    if (result.length < count) {
      final pickedIds = result.map((t) => t.id).toSet();
      for (final item in [
        ...scored.where((s) => !isLinked(s.track)),
        ...scored.where((s) => isLinked(s.track)),
      ]) {
        if (!pickedIds.contains(item.track.id)) {
          result.add(item.track);
          if (result.length >= count) break;
        }
      }
    }

    return result;
  }
}

