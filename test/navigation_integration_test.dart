import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:online_quran_flutter/navigation/main_navigation.dart';
import 'package:online_quran_flutter/screens/auth/login_screen.dart';

void main() {
  testWidgets('MainNavigation renders SurahListScreen in Tab 1 (Quran)', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      const MaterialApp(
        home: MainNavigation(),
      ),
    );
    await tester.pumpAndSettle();

    // Tap Quran destination tab
    final quranTab = find.text('Quran');
    await tester.tap(quranTab);
    await tester.pumpAndSettle();

    // Verify SurahListScreen renders instead of placeholder
    expect(find.text('Surah Index'), findsOneWidget);
    expect(find.widgetWithText(Card, 'Al-Fatiha'), findsOneWidget);
  });

  testWidgets('Selecting a Surah in Quran tab opens QuranReaderScreen and back returns', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      const MaterialApp(
        home: MainNavigation(),
      ),
    );
    await tester.pumpAndSettle();

    // Tap Quran tab
    await tester.tap(find.text('Quran'));
    await tester.pumpAndSettle();

    // Tap Surah Al-Fatiha
    await tester.tap(find.widgetWithText(Card, 'Al-Fatiha'));
    await tester.pumpAndSettle();

    // Verify QuranReaderScreen opened with Al-Fatiha
    expect(find.text('1. Al-Fatiha'), findsOneWidget);

    // Tap Back button
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    // Verify back on SurahListScreen
    expect(find.text('Surah Index'), findsOneWidget);
  });

  testWidgets('HomeScreen Resume from Ayah 255 opens QuranReaderScreen for Surah Al-Baqarah', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      const MaterialApp(
        home: MainNavigation(),
      ),
    );
    await tester.pumpAndSettle();

    // Tap Continue Reading button
    final resumeButton = find.text('Resume from ayah 255');
    await tester.tap(resumeButton);
    await tester.pumpAndSettle();

    // Verify QuranReaderScreen opened with Surah Al-Baqarah
    expect(find.text('2. Al-Baqarah'), findsOneWidget);
  });

  testWidgets('Teacher login flow opens Teacher Dashboard', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      const MaterialApp(
        home: LoginScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // Fill Teacher credentials
    final teacherCard = find.text('Teacher').first;
    await tester.ensureVisible(teacherCard);
    await tester.tap(teacherCard);
    await tester.pumpAndSettle();

    // Tap Sign In
    final signInButton = find.text('Sign In');
    await tester.ensureVisible(signInButton);
    await tester.tap(signInButton);
    await tester.pumpAndSettle();

    // Verify Teacher Dashboard opened
    expect(find.text('Teacher Tools'), findsOneWidget);
  });
}
