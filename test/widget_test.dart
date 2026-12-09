import 'package:flutter_test/flutter_test.dart';

import 'package:project_pothos/main.dart';

void main() {
  testWidgets('App launches with home screen', (WidgetTester tester) async {
    await tester.pumpWidget(const ProjectPothos());
    
    expect(find.byType(MainApp), findsOneWidget);
  });
}

