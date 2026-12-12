import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Yerel: son girilen + takip edilen oda id’leri.
class RoomHistoryStore {
  static const _recentKey = 'hadikonus_recent_room_ids';
  static const _followKey = 'hadikonus_followed_room_ids';
  static const _maxRecent = 40;

  Future<List<String>> recentIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_recentKey) ?? const [];
  }

  Future<void> pushRecent(String roomId) async {
    final prefs = await SharedPreferences.getInstance();
    final list = [...(prefs.getStringList(_recentKey) ?? <String>[])];
    list.remove(roomId);
    list.insert(0, roomId);
    if (list.length > _maxRecent) {
      list.removeRange(_maxRecent, list.length);
    }
    await prefs.setStringList(_recentKey, list);
  }

  Future<List<String>> followedIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_followKey) ?? const [];
  }

  Future<bool> isFollowed(String roomId) async {
    final ids = await followedIds();
    return ids.contains(roomId);
  }

  Future<void> toggleFollow(String roomId) async {
    final prefs = await SharedPreferences.getInstance();
    final list = [...(prefs.getStringList(_followKey) ?? <String>[])];
    if (list.contains(roomId)) {
      list.remove(roomId);
    } else {
      list.insert(0, roomId);
    }
    await prefs.setStringList(_followKey, list);
  }

  Future<void> setFollowed(List<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_followKey, ids);
  }

  /// Debug / migration helper.
  Future<String> dumpJson() async {
    return jsonEncode({
      'recent': await recentIds(),
      'followed': await followedIds(),
    });
  }
}

final roomHistoryStoreProvider = Provider<RoomHistoryStore>((ref) {
  return RoomHistoryStore();
});
