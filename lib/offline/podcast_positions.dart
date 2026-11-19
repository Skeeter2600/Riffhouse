import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Per-episode resume positions (guid -> ms) in one prefs JSON map.
class PodcastPositions {
  static const _key = 'podcast_positions_v1';

  static Future<Map<String, dynamic>> _load(SharedPreferences prefs) async {
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return {};
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return {};
    }
  }

  static Future<Duration?> get(String guid) async {
    final prefs = await SharedPreferences.getInstance();
    final ms = (await _load(prefs))[guid];
    return ms is int ? Duration(milliseconds: ms) : null;
  }

  static Future<void> save(String guid, Duration pos) async {
    final prefs = await SharedPreferences.getInstance();
    final map = await _load(prefs);
    map[guid] = pos.inMilliseconds;
    await prefs.setString(_key, jsonEncode(map));
  }

  static Future<void> clear(String guid) async {
    final prefs = await SharedPreferences.getInstance();
    final map = await _load(prefs);
    if (map.remove(guid) != null) {
      await prefs.setString(_key, jsonEncode(map));
    }
  }
}
