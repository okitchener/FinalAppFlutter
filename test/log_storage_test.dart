import 'package:flutter_test/flutter_test.dart';
import 'package:project_pothos/models/food_log.dart';
import 'package:project_pothos/models/workout_log.dart';
import 'package:project_pothos/services/database_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'food and workout logs persist, include midnight, and delete by id',
    () async {
      final db = DatabaseHelper();
      final date = DateTime(2026, 5, 4);
      final foodId = await db.insertFoodLog(
        FoodLog(mealType: 'Lunch', foodName: 'Soup', calories: 200, date: date),
      );
      final workoutId = await db.insertWorkoutLog(
        WorkoutLog(exerciseName: 'Squat', sets: 3, reps: 10, date: date),
      );
      await db.insertFoodLog(
        FoodLog(
          mealType: 'Dinner',
          foodName: 'Pasta',
          calories: 400,
          date: date.add(const Duration(days: 1)),
        ),
      );

      expect(
        (await DatabaseHelper().getFoodLogsByDate(date)).single.foodName,
        'Soup',
      );
      expect(
        (await DatabaseHelper().getWorkoutLogsByDate(date)).single.exerciseName,
        'Squat',
      );
      await db.deleteFoodLog(foodId);
      await db.deleteWorkoutLog(workoutId);
      expect(await db.getFoodLogsByDate(date), isEmpty);
      expect(await db.getWorkoutLogsByDate(date), isEmpty);
      expect((await db.getFoodLogs()).single.foodName, 'Pasta');
    },
  );
}
