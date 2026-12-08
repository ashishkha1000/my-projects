import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Minimal key-value persistence used by repositories.
///
/// Abstracted so repositories can be unit-tested with [InMemoryStore].
abstract class KeyValueStore {
  String? read(String key);
  Future<void> write(String key, String value);
  Future<void> remove(String key);

  /// Reads and decodes a JSON value. Corrupt data is logged and treated as
  /// missing so a bad write can never brick app start-up.
  Object? readJson(String key) {
    final raw = read(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } on FormatException catch (e) {
      debugPrint('Ignoring corrupt data for "$key": $e');
      return null;
    }
  }

  Future<void> writeJson(String key, Object value) => write(key, jsonEncode(value));
}

class PrefsStore extends KeyValueStore {
  PrefsStore(this._prefs);

  final SharedPreferences _prefs;

  static Future<PrefsStore> open() async => PrefsStore(await SharedPreferences.getInstance());

  @override
  String? read(String key) => _prefs.getString(key);

  @override
  Future<void> write(String key, String value) => _prefs.setString(key, value);

  @override
  Future<void> remove(String key) => _prefs.remove(key);
}

class InMemoryStore extends KeyValueStore {
  final Map<String, String> data = {};

  @override
  String? read(String key) => data[key];

  @override
  Future<void> write(String key, String value) async => data[key] = value;

  @override
  Future<void> remove(String key) async => data.remove(key);
}
