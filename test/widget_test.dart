import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:savebite_mobile/main.dart';

void main() {
  testWidgets('SaveBite landing page renders hero, steps, features, and CTA', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Less Waste, More Taste!'), findsOneWidget);
    expect(find.byKey(const Key('landing_join_button')), findsOneWidget);
    expect(find.byKey(const Key('landing_explore_button')), findsOneWidget);
    expect(find.text('Food Rescue Planner'), findsOneWidget);
    expect(find.text('Katalog Resep'), findsOneWidget);
    expect(find.text('Resep Komunitas'), findsOneWidget);
    expect(find.text('Food Rescue Request Board'), findsOneWidget);
    expect(find.text('Jurnal Jejak Makanan'), findsOneWidget);
    expect(find.byKey(const Key('landing_start_button')), findsOneWidget);
  });
}
