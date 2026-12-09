import 'dart:convert';

import 'package:http/http.dart' as http;

class Exercise {
  final String name;
  final String muscleGroup;
  final String equipment;
  final int caloriesBurnedPerRep;

  Exercise({
    required this.name,
    required this.muscleGroup,
    required this.equipment,
    this.caloriesBurnedPerRep = 0,
  });

  factory Exercise.fromJson(Map<String, dynamic> json) {
    final name = json['name'];
    final primaryMuscle = json['primary_muscle'];
    final equipment = json['equipment'];

    if (name is! String ||
        name.trim().isEmpty ||
        primaryMuscle is! String ||
        primaryMuscle.isEmpty ||
        equipment is! List) {
      throw const FormatException('Unexpected exercise data.');
    }

    return Exercise(
      name: name,
      muscleGroup: _displayLabel(primaryMuscle),
      equipment: equipment
          .map((item) {
            if (item is! String || item.isEmpty) {
              throw const FormatException(
                'Unexpected exercise equipment data.',
              );
            }
            return _displayLabel(item);
          })
          .join(', '),
    );
  }
}

String _displayLabel(String value) {
  if (value == 'none_bodyweight') return 'Bodyweight';
  return value
      .split('_')
      .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
      .join(' ');
}

class ExerciseAPI {
  static const _catalogUri = 'https://exercise-api.com/v1/exercises';

  final http.Client _client;
  Future<List<Exercise>>? _catalogFuture;

  ExerciseAPI({http.Client? client}) : _client = client ?? http.Client();

  Future<List<Exercise>> searchExercises(
    String name, {
    String? muscle,
    String? equipment,
  }) async {
    final query = _normalizeSearchText(name);
    if (query.isEmpty && muscle == null && equipment == null) {
      return [];
    }

    final catalog = await _loadCatalog();
    return catalog
        .where((exercise) {
          return (query.isEmpty ||
                  _normalizeSearchText(exercise.name).contains(query)) &&
              (muscle == null ||
                  exercise.muscleGroup.toLowerCase().contains(
                    muscle.toLowerCase(),
                  )) &&
              (equipment == null ||
                  exercise.equipment.toLowerCase().contains(
                    equipment.toLowerCase(),
                  ));
        })
        .toList(growable: false);
  }

  String _normalizeSearchText(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  Future<List<Exercise>> getExercisesByMuscle(String muscle) {
    return searchExercises('', muscle: muscle);
  }

  Future<List<Exercise>> _loadCatalog() async {
    final existingRequest = _catalogFuture;
    if (existingRequest != null) return existingRequest;

    final request = _fetchCatalog();
    _catalogFuture = request;
    try {
      return await request;
    } catch (_) {
      _catalogFuture = null;
      rethrow;
    }
  }

  Future<List<Exercise>> _fetchCatalog() async {
    final uri = Uri.parse(_catalogUri)
        .replace(queryParameters: {'limit': '200', 'sort': 'name'});
    final response = await _client
        .get(uri)
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw Exception('Exercise API request failed (${response.statusCode}).');
    }

    final body = jsonDecode(response.body);
    if (body is! Map<String, dynamic> || body['data'] is! List) {
      throw const FormatException('Unexpected exercise API response.');
    }

    return (body['data'] as List)
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const FormatException('Unexpected exercise API result.');
          }
          return Exercise.fromJson(item);
        })
        .toList(growable: false);
  }

  int estimateCaloriesBurned(String exerciseName, int sets, int reps) {
    int baseCalories = (0.5 * sets * reps).toInt();

    final lowerExercise = exerciseName.toLowerCase();
    if (lowerExercise.contains('squat') || lowerExercise.contains('deadlift')) {
      baseCalories = (baseCalories * 1.5).toInt();
    } else if (lowerExercise.contains('bench') ||
        lowerExercise.contains('press')) {
      baseCalories = (baseCalories * 1.3).toInt();
    } else if (lowerExercise.contains('cardio') ||
        lowerExercise.contains('run')) {
      baseCalories = (baseCalories * 2.0).toInt();
    }

    return baseCalories.clamp(1, 999);
  }
}
