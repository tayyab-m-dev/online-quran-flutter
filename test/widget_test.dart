import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:online_quran_flutter/models/quran_models.dart';
import 'package:online_quran_flutter/screens/auth/account_review_screen.dart';
import 'package:online_quran_flutter/screens/auth/auth_screen.dart';
import 'package:online_quran_flutter/screens/home/home_screen.dart';
import 'package:online_quran_flutter/screens/quran/surah_reader_screen.dart';
import 'package:online_quran_flutter/screens/quran/surah_list_screen.dart';
import 'package:online_quran_flutter/services/quran_repository.dart';
import 'package:online_quran_flutter/services/recitation_service.dart';
import 'package:online_quran_flutter/services/user_state_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  testWidgets(
    'guest bookmark tap opens prompt and Continue Reading dismisses',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        MaterialApp(home: SurahReaderScreen(surah: _readerFixture(number: 1))),
      );
      await tester.pumpAndSettle();

      const prompt =
          'Create your free Tilawa account to track your Quran journey.';
      expect(find.text(prompt), findsNothing);

      await tester.tap(find.byTooltip('Bookmark selected Ayah'));
      await tester.pumpAndSettle();
      expect(find.text(prompt), findsOneWidget);

      await tester.tap(find.text('Continue Reading'));
      await tester.pumpAndSettle();
      expect(find.text(prompt), findsNothing);
      expect(find.byType(SurahReaderScreen), findsOneWidget);
      expect(UserStateService.instance.isBookmarked(1, 1), isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('guest prompt opens the existing auth screen in either mode', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(home: SurahReaderScreen(surah: _readerFixture(number: 2))),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Bookmark selected Ayah'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<AuthScreen>(find.byType(AuthScreen)).startOnRegister,
      isFalse,
    );

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Bookmark selected Ayah'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<AuthScreen>(find.byType(AuthScreen)).startOnRegister,
      isTrue,
    );
  });

  testWidgets('guest Bookmarks shortcut prompts before opening the screen', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: HomeScreen()));

    await tester.tap(find.text('Bookmarks'));
    await tester.pumpAndSettle();
    expect(
      find.text('Create your free Tilawa account to track your Quran journey.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Continue Reading'));
    await tester.pumpAndSettle();
    expect(find.text('Bookmarks'), findsOneWidget);
    expect(find.text('Search bookmarks...'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('guest prompt scrolls on a small screen with large text', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: MaterialApp(
          home: SurahReaderScreen(surah: _readerFixture(number: 3)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Bookmark selected Ayah'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continue Reading'));
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Continue Reading'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('signed-in users bookmark without seeing the guest prompt', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'api_user': jsonEncode({'role': 'student', 'status': 'ACTIVE'}),
    });
    await tester.pumpWidget(
      MaterialApp(home: SurahReaderScreen(surah: _readerFixture(number: 77))),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Bookmark selected Ayah'));
    await tester.pumpAndSettle();
    expect(
      find.text('Create your free Tilawa account to track your Quran journey.'),
      findsNothing,
    );
    expect(UserStateService.instance.isBookmarked(77, 1), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('registration only offers student and teacher roles', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(home: AuthScreen(startOnRegister: true)),
    );

    expect(find.text('Student'), findsOneWidget);
    expect(find.text('Teacher'), findsOneWidget);
    expect(find.text('Admin'), findsNothing);
    expect(find.text('Phone Number'), findsOneWidget);
  });

  testWidgets(
    'rejected account screen displays its reason and submission date',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AccountReviewScreen(
            initialAccount: {
              'status': 'REJECTED',
              'submitted_at': '2026-12-10T00:00:00.000Z',
              'rejection_reason': 'Please confirm your phone number.',
            },
            onApproved: () {},
            onLogout: () async {},
          ),
        ),
      );

      expect(find.text('REJECTED'), findsOneWidget);
      expect(find.text('Please confirm your phone number.'), findsOneWidget);
      expect(find.text('10/12/2026'), findsOneWidget);
    },
  );
}

IconButton _buttonByTooltip(WidgetTester tester, String tooltip) =>
    tester.widget<IconButton>(
      find.byWidgetPredicate(
        (widget) => widget is IconButton && widget.tooltip == tooltip,
      ),
    );
