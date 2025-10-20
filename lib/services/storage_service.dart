import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const String _key = 'webrtcReactValues';

  Future<Map<String, String>> getValues() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_key);
      
      if (jsonString != null && jsonString.isNotEmpty) {
        final Map<String, dynamic> decoded = json.decode(jsonString);
        return decoded.map((key, value) => MapEntry(key, value.toString()));
      }
    } catch (e) {
      print('Error loading values: $e');
    }
    return {};
  }

  Future<void> setValues(Map<String, String> values) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = json.encode(values);
      await prefs.setString(_key, jsonString);
    } catch (e) {
      print('Error saving values: $e');
    }
  }

  Future<String?> getValue(String key) async {
    final values = await getValues();
    return values[key];
  }

  Future<void> setValue(String key, String value) async {
    final values = await getValues();
    values[key] = value;
    await setValues(values);
  }
}