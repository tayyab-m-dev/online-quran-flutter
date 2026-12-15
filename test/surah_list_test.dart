import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:online_quran_flutter/models/surah.dart';
import 'package:online_quran_flutter/screens/quran/surah_list_screen.dart';

void main() {
  testWidgets('SurahListScreen renders header, search, filter chips and surahs', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    Surah? selectedSurah;

    await tester.pumpWidget(
      MaterialApp(
        home: SurahListScreen(
          onSelectSurah: (surah) {
            selectedSurah = surah;
          },
        ),
      ),
    );

    // Verify filter chips exist
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Meccan'), findsOneWidget);
    expect(find.text('Medinan'), findsOneWidget);

    // Verify Surah Al-Fatiha card is displayed
    expect(find.widgetWithText(Card, 'Al-Fatiha'), findsOneWidget);
    expect(find.text('The Opening'), findsOneWidget);

    // Tap on Surah Al-Fatiha card
    await tester.tap(find.widgetWithText(Card, 'Al-Fatiha'));
    await tester.pumpAndSettle();

    expect(selectedSurah, isNotNull);
    expect(selectedSurah!.number, equals(1));
    expect(selectedSurah!.englishName, equals('Al-Fatiha'));
  });

  testWidgets('SurahListScreen search filters by English name, Arabic name, and Surah number', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        home: SurahListScreen(
          onSelectSurah: (_) {},
        ),
      ),
    );

    // Search for "Ya-Sin"
    final searchField = find.byType(TextField);
    await tester.enterText(searchField, 'Ya-Sin');
    await tester.pumpAndSettle();

    expect(find.byType(Card), findsOneWidget);
    expect(find.widgetWithText(Card, 'Al-Fatiha'), findsNothing);

    // Clear search and search by Surah number "112"
    await tester.enterText(searchField, '112');
    await tester.pumpAndSettle();

    expect(find.widgetWithText(Card, 'Al-Ikhlas'), findsOneWidget);
    expect(find.widgetWithText(Card, 'Al-Fatiha'), findsNothing);
  });

  testWidgets('SurahListScreen filter chips (Meccan vs Medinan) filter correctly', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        home: SurahListScreen(
          onSelectSurah: (_) {},
        ),
      ),
    );

    // Tap Medinan filter chip
    await tester.tap(find.text('Medinan'));
    await tester.pumpAndSettle();

    // Surah 2 (Al-Baqarah) is Medinan, Surah 1 (Al-Fatiha) is Meccan
    expect(find.widgetWithText(Card, 'Al-Baqarah'), findsOneWidget);
    expect(find.widgetWithText(Card, 'Al-Fatiha'), findsNothing);

    // Combine Medinan filter with search 'Ali'
    final searchField = find.byType(TextField);
    await tester.enterText(searchField, 'Ali');
    await tester.pumpAndSettle();

    expect(find.widgetWithText(Card, "Ali 'Imran"), findsOneWidget);
    expect(find.widgetWithText(Card, 'Al-Baqarah'), findsNothing);
  });

  testWidgets('SurahListScreen renders search field layout cleanly on narrow 300px width', (tester) async {
    tester.view.physicalSize = const Size(300, 700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        home: SurahListScreen(
          onSelectSurah: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);
  });
}
