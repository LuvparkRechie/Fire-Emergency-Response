import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class StorageData {
  static Future<void> clearData() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  static Future<void> saveData(String key, String value) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }

  static Future<dynamic> getData(String key) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? res = prefs.getString(key);

    return (res == null) ? null : jsonDecode(res);
  }

  static Future<bool> saveNotifIfNotExists({
    required String notifId,
    required String reportId,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    final String? raw = prefs.getString('notif_id');
    List<Map<String, dynamic>> stored = raw == null
        ? []
        : List<Map<String, dynamic>>.from(jsonDecode(raw));

    final exists = stored.any(
      (e) => e['bfp_id'] == notifId && e['report_id'] == reportId,
    );

    if (exists) return false; // 🔴 already exists

    stored.add({'bfp_id': notifId, 'report_id': reportId});

    await prefs.setString('bfp_id', jsonEncode(stored));
    return true; // 🟢 newly added
  }

  static Future<dynamic> getStoredNotifId() async {
    final prefs = await SharedPreferences.getInstance();

    String? data = prefs.getString('notif_id');

    if (data == null || data.isEmpty) {
      return [];
    }
    return jsonDecode(data);
  }
}
