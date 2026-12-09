import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:project_pothos/services/exercise_api.dart';

void main() {
  test('loads the catalog once and filters exercises locally', () async {
    var requestCount = 0;
    final client = MockClient((request) async {
      requestCount++;
      expect(request.url.host, 'exercise-api.com');
      expect(request.url.path, '/v1/exercises');
      expect(request.url.queryParameters['limit'], '200');
      return http.Response(
        jsonEncode({
          'object': 'list',
          'data': [
            {
              'name': 'Barbell Squat',
              'primary_muscle': 'quads',
              'equipment': ['barbell', 'power_rack'],
            },
            {
              'name': 'Dumbbell Shoulder Press',
              'primary_muscle': 'front_delts',
              'equipment': ['dumbbells'],
            },
            {
              'name': 'Push-up',
              'primary_muscle': 'chest',
              'equipment': ['none_bodyweight'],
            },
          ],
        }),
        200,
      );
    });
    final api = ExerciseAPI(client: client);

    final squatResults = await api.searchExercises('squat');
    final pressResults = await api.searchExercises('press');
    final pushupResults = await api.searchExercises('pushup');
    final quadResults = await api.getExercisesByMuscle('Quads');

    expect(squatResults, hasLength(1));
    expect(squatResults.single.muscleGroup, 'Quads');
    expect(squatResults.single.equipment, 'Barbell, Power Rack');
    expect(pressResults.single.name, 'Dumbbell Shoulder Press');
    expect(pushupResults.single.equipment, 'Bodyweight');
    expect(quadResults.single.name, 'Barbell Squat');
    expect(requestCount, 1);
  });

  test(
    'reports failed API responses instead of returning no results',
    () async {
      final api = ExerciseAPI(
        client: MockClient(
          (_) async => http.Response('Service unavailable', 503),
        ),
      );

      await expectLater(
        api.searchExercises('squat'),
        throwsA(isA<Exception>()),
      );
    },
  );
}
