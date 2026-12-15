import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:online_quran_flutter/app.dart';
import 'package:online_quran_flutter/navigation/main_navigation.dart';

void main() {
  testWidgets('Quran app starts on WelcomeScreen', (tester) async {
    await tester.pumpWidget(const QuranApp());

    expect(find.text('Online Quran System'), findsWidgets);
    expect(find.text('Get Started'), findsOneWidget);
    expect(find.text('I Already Have an Account'), findsOneWidget);
  });

  testWidgets('MainNavigation displays bottom navigation destinations', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MainNavigation(),
      ),
    );

    expect(find.text('Home'), findsWidgets);
    expect(find.text('Quran'), findsOneWidget);
    expect(find.text('Courses'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });
}
