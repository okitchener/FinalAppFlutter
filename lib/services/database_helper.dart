import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/food_log.dart';
import '../models/user_profile.dart';
import '../models/workout_log.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();

  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  Future<SharedPreferences> get _preferences => SharedPreferences.getInstance();

  Future<void> _write(String key, String value) async {
    final prefs = await _preferences;
    if (!await prefs.setString(key, value)) {
      throw Exception('Could not save $key.');
    }
  }

  Future<int> insertFoodLog(FoodLog foodLog) async {
    final logs = await getFoodLogs();
    final nextId =
        logs.fold<int>(0, (max, log) => (log.id ?? 0) > max ? log.id! : max) +
        1;
    final data = foodLog.toMap()..['id'] = nextId;
    logs.add(FoodLog.fromMap(data));
    await _write(
      'food_logs',
      jsonEncode(logs.map((log) => log.toMap()).toList()),
    );
    return nextId;
  }

  Future<List<FoodLog>> getFoodLogs() async {
    final prefs = await _preferences;
    final List<dynamic> maps = jsonDecode(prefs.getString('food_logs') ?? '[]');
    return maps
        .map((map) => FoodLog.fromMap(Map<String, dynamic>.from(map)))
        .toList();
  }

  Future<List<FoodLog>> getFoodLogsByDate(DateTime date) async {
    final logs = await getFoodLogs();
    final start = DateTime(date.year, date.month, date.day);
    final end = DateTime(date.year, date.month, date.day + 1);
    return logs
        .where((log) => !log.date.isBefore(start) && log.date.isBefore(end))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  Future<int> deleteFoodLog(int id) async {
    final logs = await getFoodLogs();
    final oldLength = logs.length;
    logs.removeWhere((log) => log.id == id);
    await _write(
      'food_logs',
      jsonEncode(logs.map((log) => log.toMap()).toList()),
    );
    return oldLength - logs.length;
  }

  Future<int> insertWorkoutLog(WorkoutLog workoutLog) async {
    final logs = await getWorkoutLogs();
    final nextId =
        logs.fold<int>(0, (max, log) => (log.id ?? 0) > max ? log.id! : max) +
        1;
    final data = workoutLog.toMap()..['id'] = nextId;
    logs.add(WorkoutLog.fromMap(data));
    await _write(
      'workout_logs',
      jsonEncode(logs.map((log) => log.toMap()).toList()),
    );
    return nextId;
  }

  Future<List<WorkoutLog>> getWorkoutLogs() async {
    final prefs = await _preferences;
    final List<dynamic> maps = jsonDecode(
      prefs.getString('workout_logs') ?? '[]',
    );
    return maps
        .map((map) => WorkoutLog.fromMap(Map<String, dynamic>.from(map)))
        .toList();
  }

  Future<List<WorkoutLog>> getWorkoutLogsByDate(DateTime date) async {
    final logs = await getWorkoutLogs();
    final start = DateTime(date.year, date.month, date.day);
    final end = DateTime(date.year, date.month, date.day + 1);
    return logs
        .where((log) => !log.date.isBefore(start) && log.date.isBefore(end))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  Future<int> deleteWorkoutLog(int id) async {
    final logs = await getWorkoutLogs();
    final oldLength = logs.length;
    logs.removeWhere((log) => log.id == id);
    await _write(
      'workout_logs',
      jsonEncode(logs.map((log) => log.toMap()).toList()),
    );
    return oldLength - logs.length;
  }

  Future<int> insertUserProfile(UserProfile profile) async {
    if (kIsWeb) {
      await _write('user_profile', jsonEncode(profile.toMap()));
      return profile.id ?? 1;
    }
    return 1;
  }

  Future<UserProfile?> getUserProfile() async {
    if (kIsWeb) {
      final prefs = await _preferences;
      final data = prefs.getString('user_profile');
      if (data == null) return null;
      return UserProfile.fromMap(Map<String, dynamic>.from(jsonDecode(data)));
    }
    return null;
  }

  Future<int> updateUserProfile(UserProfile profile) async {
    if (kIsWeb) {
      await _write('user_profile', jsonEncode(profile.toMap()));
      return 1;
    }
    return 1;
  }
}
