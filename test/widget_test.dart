import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:online_quran_flutter/models/quran_models.dart';
import 'package:online_quran_flutter/screens/home/home_screen.dart';
import 'package:online_quran_flutter/screens/quran/surah_reader_screen.dart';
import 'package:online_quran_flutter/screens/quran/surah_list_screen.dart';
import 'package:online_quran_flutter/services/quran_repository.dart';
import 'package:online_quran_flutter/services/recitation_service.dart';

/// Builds a tiny 114-surah fixture (1 verse each) so the parser can be tested
/// without the real data files.
String _fixture({String translationPrefix = 'T'}) {
  final surahs = List<Map<String, dynamic>>.generate(114, (i) {
    final id = i + 1;
    return <String, dynamic>{
      'id': id,
      'name': 'name$id',
      'transliteration': 'Surah $id',
      'translation': 'Meaning $id',
      'type': id % 2 == 0 ? 'medinan' : 'meccan',
      'total_verses': 1,
      'verses': [
        {'id': 1, 'text': 'ar$id', 'translation': '$translationPrefix$id'},
      ],
    };
  });
  return jsonEncode(surahs);
}

Surah _readerFixture({required int number}) => Surah(
  number: number,
  arabicName: 'اختبار',
  transliteration: 'Sample Surah',
  englishMeaning: 'Sample',
  urduMeaning: 'نمونہ',
  revelationType: 'meccan',
  verses: const [
    Verse(
      number: 1,
      arabic: 'ARABIC_SAMPLE',
      english: 'ENGLISH_SAMPLE',
      urdu: 'URDU_SAMPLE',
    ),
    Verse(
      number: 2,
      arabic: 'ARABIC_SAMPLE_TWO',
      english: 'ENGLISH_SAMPLE_TWO',
      urdu: 'URDU_SAMPLE_TWO',
    ),
  ],
);

Future<void> _pumpSurahList(WidgetTester tester) async {
  await tester.runAsync(() => QuranRepository.instance.load());
  await tester.pumpWidget(const MaterialApp(home: SurahListScreen()));
  await tester.pump();
}

void main() {
  group('parseQuranJson', () {
    test('parses 114 surahs and merges both translations', () {
      final result = parseQuranJson([
        _fixture(),
        _fixture(translationPrefix: 'U'),
      ]);
      expect(result.length, 114);
      expect(result.first.verses.first.english, 'T1');
      expect(result.first.verses.first.urdu, 'U1');
      expect(result[1].revelationLabel, 'Medinan');
    });

    test('rejects data that does not contain 114 surahs', () {
      expect(
        () => parseQuranJson(['[]', '[]']),
        throwsA(isA<FormatException>()),
      );
    });
  });

  testWidgets('Home screen shows the main shortcuts', (tester) async {
    await tester.runAsync(() => QuranRepository.instance.load());
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));
    expect(find.text('Quick Access'), findsOneWidget);
    expect(find.text('Bookmarks'), findsOneWidget);
    expect(find.text('Daily Goal'), findsOneWidget);
  });

  testWidgets('Surah list searches by name, number, and Arabic', (
    tester,
  ) async {
    await _pumpSurahList(tester);

    expect(find.text('114 Surahs'), findsOneWidget);
    expect(find.text('Al-Fatihah'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Baqarah');
    await tester.pumpAndSettle();
    expect(find.text('1 Surahs'), findsOneWidget);
    expect(find.text('Al-Baqarah'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '2');
    await tester.pumpAndSettle();
    expect(find.text('1 Surahs'), findsOneWidget);
    expect(find.text('Al-Baqarah'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'الفاتحة');
    await tester.pumpAndSettle();
    expect(find.text('1 Surahs'), findsOneWidget);
    expect(find.text('Al-Fatihah'), findsOneWidget);
  });

  testWidgets('Surah filter combines with search and shows empty state', (
    tester,
  ) async {
    await _pumpSurahList(tester);

    await tester.tap(find.text('Madani'));
    await tester.pumpAndSettle();
    expect(find.text('Al-Baqarah'), findsOneWidget);
    expect(find.text('Madani', skipOffstage: true), findsWidgets);

    await tester.enterText(find.byType(TextField), '1');
    await tester.pumpAndSettle();
    expect(find.text('No Surah found'), findsOneWidget);
    expect(find.text('0 Surahs'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '');
    await tester.tap(find.text('Makki'));
    await tester.pumpAndSettle();
    expect(find.text('86 Surahs'), findsOneWidget);
    expect(find.text('Al-Fatihah'), findsOneWidget);
    expect(find.text('Al-Baqarah'), findsNothing);
  });

  testWidgets('search action focuses field without small-screen overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.runAsync(() => QuranRepository.instance.load());
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.7)),
        child: const MaterialApp(home: SurahListScreen()),
      ),
    );
    await tester.pump();

    await tester.tap(find.byTooltip('Focus Surah search'));
    await tester.pump();

    expect(
      tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus,
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('reader selects translation, shares unchanged verse text, and '
      'disables previous Surah at the beginning', (tester) async {
    const shareChannel = MethodChannel('dev.fluttercommunity.plus/share');
    String? sharedText;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(shareChannel, (call) async {
          sharedText = (call.arguments as Map)['text'] as String?;
          return 'success';
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(shareChannel, null),
    );

    await tester.pumpWidget(
      MaterialApp(home: SurahReaderScreen(surah: _readerFixture(number: 1))),
    );
    await tester.pumpAndSettle();

    expect(_buttonByTooltip(tester, 'Previous Surah').onPressed, isNull);
    expect(_buttonByTooltip(tester, 'Next Surah').onPressed, isNotNull);

    await tester.tap(find.text('Translation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Urdu').last);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    expect(sharedText, 'ARABIC_SAMPLE\n\nURDU_SAMPLE\n\n1:1');

    await tester.tap(find.byTooltip('Playback speed'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1.25x'));
    await tester.pumpAndSettle();
    expect(RecitationService.instance.speed, 1.25);
    await RecitationService.instance.setSpeed(1);
  });

  testWidgets('reader has no overflow on small screens at large text size', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: MaterialApp(
          home: SurahReaderScreen(surah: _readerFixture(number: 114)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(_buttonByTooltip(tester, 'Previous Surah').onPressed, isNotNull);
    expect(_buttonByTooltip(tester, 'Next Surah').onPressed, isNull);
    expect(tester.takeException(), isNull);
  });
}

IconButton _buttonByTooltip(WidgetTester tester, String tooltip) =>
    tester.widget<IconButton>(
      find.byWidgetPredicate(
        (widget) => widget is IconButton && widget.tooltip == tooltip,
      ),
    );
