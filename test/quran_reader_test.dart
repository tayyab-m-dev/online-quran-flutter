import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:online_quran_flutter/data/quran_data.dart';
import 'package:online_quran_flutter/screens/quran/quran_reader_screen.dart';

void main() {
  testWidgets('QuranReaderScreen displays Surah info, Ayah list, placeholders and Bismillah', (tester) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final fatiha = QuranData.surahs[0];

    await tester.pumpWidget(
      MaterialApp(
        home: QuranReaderScreen(surah: fatiha),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Surah header info & authentic text
    expect(find.text('1. Al-Fatiha'), findsOneWidget);
    expect(find.text('الفاتحة'), findsWidgets);
    expect(find.text('بِسْمِ اللهِ الرَّحْمٰنِ الرَّحِيمِ'), findsOneWidget);
    expect(find.textContaining('In the name of Allah, the Entirely Merciful'), findsWidgets);
    expect(find.textContaining('[All] praise is [due] to Allah'), findsWidgets);
  });

  testWidgets('QuranReaderScreen highlights selected initialAyahNumber and handles invalid numbers safely', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    // Test Ayah 255 for Surah Al-Baqarah
    final baqarah = QuranData.surahs[1];

    await tester.pumpWidget(
      MaterialApp(
        home: QuranReaderScreen(
          surah: baqarah,
          initialAyahNumber: 255,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2. Al-Baqarah'), findsOneWidget);

    final selectedAyahFinder = find.text('SELECTED AYAH 255');
    await tester.scrollUntilVisible(selectedAyahFinder, 200, scrollable: find.byType(Scrollable).first);
    expect(selectedAyahFinder, findsOneWidget);

    // Test invalid Ayah number 999 handles safely without crashing
    await tester.pumpWidget(
      MaterialApp(
        home: QuranReaderScreen(
          surah: baqarah,
          initialAyahNumber: 999,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2. Al-Baqarah'), findsOneWidget);
  });

  testWidgets('QuranReaderScreen font size controls work', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final fatiha = QuranData.surahs[0];

    await tester.pumpWidget(
      MaterialApp(
        home: QuranReaderScreen(surah: fatiha),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('24 pt'), findsOneWidget);

    // Increase font size
    await tester.tap(find.byTooltip('Increase Font Size'));
    await tester.pumpAndSettle();

    expect(find.text('26 pt'), findsOneWidget);

    // Decrease font size
    await tester.tap(find.byTooltip('Decrease Font Size'));
    await tester.pumpAndSettle();

    expect(find.text('24 pt'), findsOneWidget);
  });

  testWidgets('QuranReaderScreen bookmark toggle works', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final fatiha = QuranData.surahs[0];

    await tester.pumpWidget(
      MaterialApp(
        home: QuranReaderScreen(surah: fatiha),
      ),
    );
    await tester.pumpAndSettle();

    final bookmarkButton = find.byTooltip('Bookmark Ayah').first;
    await tester.tap(bookmarkButton);
    await tester.pumpAndSettle();

    expect(find.byTooltip('Remove Bookmark'), findsWidgets);
  });

  testWidgets('QuranReaderScreen boundary checks for Previous/Next Surah navigation', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    // Test Surah 1 (Al-Fatiha)
    final fatiha = QuranData.surahs[0];
    await tester.pumpWidget(
      MaterialApp(
        home: QuranReaderScreen(surah: fatiha),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Start of Quran'), findsOneWidget);

    // Tap Next Surah button
    final nextButtonFinder = find.text('Surah Al-Baqarah');
    await tester.tap(nextButtonFinder);
    await tester.pumpAndSettle();

    expect(find.text('2. Al-Baqarah'), findsOneWidget);

    // Test Surah 114 (An-Nas)
    final nas = QuranData.surahs[113];
    await tester.pumpWidget(
      MaterialApp(
        home: QuranReaderScreen(surah: nas),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('End of Quran'), findsOneWidget);
  });
}
