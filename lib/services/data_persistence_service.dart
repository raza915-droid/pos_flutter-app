import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class DataPersistenceService {
  static final DataPersistenceService _instance =
      DataPersistenceService._internal();

  factory DataPersistenceService() {
    return _instance;
  }

  DataPersistenceService._internal();

  SharedPreferences? _prefs;
  Completer<SharedPreferences>? _initCompleter;

  Future<void> init() async {
    if (_prefs != null) {
      return;
    }
    if (_initCompleter != null) {
      await _initCompleter!.future;
      return;
    }

    _initCompleter = Completer<SharedPreferences>();
    try {
      final prefs = await SharedPreferences.getInstance();
      _prefs = prefs;
      _initCompleter!.complete(prefs);
    } catch (e) {
      _initCompleter!.completeError(e);
      rethrow;
    }
  }

  Future<SharedPreferences> _ensurePrefs() async {
    if (_prefs == null) {
      await init();
    }
    return _prefs!;
  }

  Future<bool> saveList<T>(String key, List<T> items, Function(T) toJson) async {
    try {
      final prefs = await _ensurePrefs();
      final jsonList = items.map((item) => toJson(item)).toList();
      return await prefs.setString(key, jsonEncode(jsonList));
    } catch (e) {
      print('Error saving list: $e');
      return false;
    }
  }

  Future<List<T>> loadList<T>(
      String key, T Function(Map<String, dynamic>) fromJson) async {
    try {
      final prefs = await _ensurePrefs();
      final jsonString = prefs.getString(key);
      if (jsonString == null || jsonString.isEmpty) {
        return [];
      }
      final jsonList = jsonDecode(jsonString) as List;
      return jsonList
          .map((item) => fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      print('Error loading list: $e');
      return [];
    }
  }

  Future<bool> saveString(String key, String value) async {
    try {
      final prefs = await _ensurePrefs();
      return await prefs.setString(key, value);
    } catch (e) {
      print('Error saving string: $e');
      return false;
    }
  }

  String? loadString(String key) {
    try {
      return _prefs?.getString(key);
    } catch (e) {
      print('Error loading string: $e');
      return null;
    }
  }

  Future<bool> clearAll() async {
    try {
      final prefs = await _ensurePrefs();
      return await prefs.clear();
    } catch (e) {
      print('Error clearing all data: $e');
      return false;
    }
  }

  Future<bool> clearKey(String key) async {
    try {
      final prefs = await _ensurePrefs();
      return await prefs.remove(key);
    } catch (e) {
      print('Error clearing all data: $e');
      return false;
    }
  }
}
