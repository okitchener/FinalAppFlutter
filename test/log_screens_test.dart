import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_pothos/screens/diet_tracker_screen.dart';
import 'package:project_pothos/screens/workout_tracker_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('food can be added, reopened, and deleted', (tester) async {
    tester.view.physicalSize = const Size(1000, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: DietTrackerScreen()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'A');
    await tester.enterText(find.byType(TextField).at(1), '150');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Log Food'));
    await tester.pumpAndSettle();
    expect(find.text('A'), findsOneWidget);
    expect(find.text('Total: 150 kcal'), findsOneWidget);

    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pumpWidget(const MaterialApp(home: DietTrackerScreen()));
    await tester.pumpAndSettle();
    expect(find.text('A'), findsOneWidget);
    await tester.tap(find.byTooltip('Delete food'));
    await tester.pumpAndSettle();
    expect(find.text('A'), findsNothing);
    expect(find.text('Total: 0 kcal'), findsOneWidget);
  });

  testWidgets('workouts validate numbers and can be reopened and deleted', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: WorkoutTrackerScreen()));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'X');
    await tester.enterText(find.byType(TextField).at(1), 'no');
    await tester.enterText(find.byType(TextField).at(2), '10');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Log Workout'));
    await tester.pumpAndSettle();
    expect(find.textContaining('positive whole numbers'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(1), '3');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Log Workout'));
    await tester.pumpAndSettle();
    expect(find.text('X'), findsOneWidget);
    expect(find.text('3 sets completed'), findsOneWidget);

    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.pumpWidget(const MaterialApp(home: WorkoutTrackerScreen()));
    await tester.pumpAndSettle();
    expect(find.text('X'), findsOneWidget);
    await tester.tap(find.byTooltip('Delete workout'));
    await tester.pumpAndSettle();
    expect(find.text('X'), findsNothing);
    expect(find.text('0 sets completed'), findsOneWidget);
  });

  testWidgets('log forms fit a narrow viewport', (tester) async {
    tester.view.physicalSize = const Size(312, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: DietTrackerScreen()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const MaterialApp(home: WorkoutTrackerScreen()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
