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
import 'package:online_quran_flutter/screens/student/student_dashboard_screen.dart';
import 'package:online_quran_flutter/screens/student/student_course_application_screen.dart';
import 'package:online_quran_flutter/screens/student/student_notifications_screen.dart';
import 'package:online_quran_flutter/screens/student/student_profile_screen.dart';
import 'package:online_quran_flutter/screens/student/student_progress_screen.dart';
import 'package:online_quran_flutter/screens/student/student_reading_history_screen.dart';
import 'package:online_quran_flutter/services/quran_repository.dart';
import 'package:online_quran_flutter/services/recitation_service.dart';
import 'package:online_quran_flutter/services/user_state_service.dart';
import 'package:online_quran_flutter/widgets/course_card.dart';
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

Map<String, dynamic> _dashboardFixture() => {
  'profile': {'full_name': 'Amina Example', 'avatar_url': null},
  'stats': {
    'current_streak': 2,
    'longest_streak': 3,
    'total_ayahs_read': 14,
    'active_courses': 1,
    'completed_lessons': 1,
  },
  'continue_reading': {
    'surah_number': 2,
    'surah_name': 'Al-Baqarah',
    'last_ayah': 5,
    'total_ayahs': 286,
    'progress': 0.02,
  },
  'daily_goal': {
    'type': 'AYAHS_COUNT',
    'target': 10,
    'ayahs_read_today': 2,
    'listening_seconds_today': 30,
    'translation_ayahs_today': 1,
    'completed': false,
    'progress': 0.2,
  },
  'streak': {
    'current': 2,
    'longest': 3,
    'days': [
      for (var i = 1; i <= 7; i++)
        {
          'date': '2026-03-${i.toString().padLeft(2, '0')}',
          'qualified': i <= 2,
          'is_today': i == 2,
        },
    ],
  },
  'courses': [
    {
      'id': 'course-1',
      'title': 'TEST Tajwid',
      'teacher_name': 'Teacher Example',
      'total_lessons': 2,
      'completed_lessons': 1,
      'progress': 0.5,
      'next_class_title': null,
      'next_class_start': null,
    },
  ],
};

Map<String, dynamic> _emptyDashboardFixture() => {
  'profile': {'full_name': 'Student Example', 'avatar_url': null},
  'stats': {
    'current_streak': 0,
    'longest_streak': 0,
    'total_ayahs_read': 0,
    'active_courses': 0,
    'completed_lessons': 0,
  },
  'continue_reading': null,
  'daily_goal': {
    'type': 'AYAHS_COUNT',
    'target': 10,
    'is_default': true,
    'ayahs_read_today': 0,
    'listening_seconds_today': 0,
    'translation_ayahs_today': 0,
    'completed': false,
    'progress': 0,
  },
  'streak': {'current': 0, 'longest': 0, 'days': <Map<String, dynamic>>[]},
  'courses': <Map<String, dynamic>>[],
};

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
          'Create your free Tilawah account to track your Quran journey.';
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
      find.text(
        'Create your free Tilawah account to track your Quran journey.',
      ),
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
      find.text(
        'Create your free Tilawah account to track your Quran journey.',
      ),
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

  testWidgets('student dashboard uses two stat columns on phones', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: StudentDashboardScreen(
          onOpenQuran: () {},
          onOpenCourses: () {},
          onOpenMyCourses: () {},
          onOpenProgress: () {},
          onOpenProfile: () {},
          loadDashboard: () async => _dashboardFixture(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final streakPosition = tester.getTopLeft(find.text('Current Streak'));
    final readingPosition = tester.getTopLeft(find.text('Total Reading'));
    final coursesPosition = tester.getTopLeft(find.text('Active Courses'));
    expect((streakPosition.dy - readingPosition.dy).abs(), lessThan(1));
    expect(coursesPosition.dy, greaterThan(streakPosition.dy));
    expect(find.text('Amina Example'), findsOneWidget);
    expect(find.text('TEST Tajwid'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('student dashboard uses one stat row on wide screens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1024, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: StudentDashboardScreen(
          onOpenQuran: () {},
          onOpenCourses: () {},
          onOpenMyCourses: () {},
          onOpenProgress: () {},
          onOpenProfile: () {},
          loadDashboard: () async => _dashboardFixture(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final streakPosition = tester.getTopLeft(find.text('Current Streak'));
    final readingPosition = tester.getTopLeft(find.text('Total Reading'));
    final coursesPosition = tester.getTopLeft(find.text('Active Courses'));
    expect((streakPosition.dy - readingPosition.dy).abs(), lessThan(1));
    expect((streakPosition.dy - coursesPosition.dy).abs(), lessThan(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('student dashboard shows honest zero and empty states', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: StudentDashboardScreen(
          onOpenQuran: () {},
          onOpenCourses: () {},
          onOpenMyCourses: () {},
          onOpenProgress: () {},
          onOpenProfile: () {},
          loadDashboard: () async => _emptyDashboardFixture(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('0 days'), findsOneWidget);
    expect(find.text('0 ayahs'), findsOneWidget);
    expect(find.text('Start your reading journey'), findsOneWidget);
    expect(find.text('Target: 10 ayahs (default)'), findsOneWidget);
    expect(find.text('No active courses yet.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard load errors have a working retry state', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: StudentDashboardScreen(
          onOpenQuran: () {},
          onOpenCourses: () {},
          onOpenMyCourses: () {},
          onOpenProgress: () {},
          onOpenProfile: () {},
          loadDashboard: () async {
            attempts += 1;
            if (attempts == 1) throw StateError('offline');
            return _emptyDashboardFixture();
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load your dashboard.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('No active courses yet.'), findsOneWidget);
    expect(attempts, 2);
  });

  testWidgets('student dashboard shows and refreshes the unread badge', (
    tester,
  ) async {
    var countCalls = 0;
    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        home: StudentDashboardScreen(
          onOpenQuran: () {},
          onOpenCourses: () {},
          onOpenMyCourses: () {},
          onOpenProgress: () {},
          onOpenProfile: () {},
          onOpenNotifications: () async {
            opened = true;
          },
          loadUnreadCount: () async => ++countCalls == 1 ? 3 : 0,
          loadDashboard: () async => _emptyDashboardFixture(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('3'), findsOneWidget);
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();

    expect(opened, isTrue);
    expect(find.text('3'), findsNothing);
    expect(countCalls, 2);
  });

  testWidgets('student progress shows recorded empty states on a phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: StudentProgressScreen(
          loadProgress: ({required from, required to}) async => {
            'summary': {
              'total_ayahs_read': 0,
              'listening_seconds': 0,
              'translation_ayahs': 0,
              'active_streak': 0,
              'longest_streak': 0,
              'active_days': 0,
              'reading_seconds': 0,
            },
            'daily_reading': [],
            'weekly_listening': [],
            'reading_vs_listening': [],
            'course_completion': [],
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ayahs read'), findsOneWidget);
    expect(
      find.text('No reading activity recorded in this period.'),
      findsOneWidget,
    );
    expect(
      find.text('No listening activity recorded in this period.'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('No active courses yet.'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('No active courses yet.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('student progress renders real course completion data', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: StudentProgressScreen(
          loadProgress: ({required from, required to}) async => {
            'summary': {
              'total_ayahs_read': 12,
              'listening_seconds': 120,
              'translation_ayahs': 4,
              'active_streak': 2,
              'longest_streak': 3,
              'active_days': 2,
              'reading_seconds': 300,
            },
            'daily_reading': [
              {'date': '2026-03-10', 'ayahs_read': 12},
            ],
            'weekly_listening': [
              {'week_start': '2026-03-09', 'listening_seconds': 120},
            ],
            'reading_vs_listening': [
              {
                'date': '2026-03-10',
                'reading_seconds': 300,
                'listening_seconds': 120,
              },
            ],
            'course_completion': [
              {
                'id': 'course-1',
                'title': 'TEST Tajwid',
                'total_lessons': 4,
                'completed_lessons': 2,
                'progress': 0.5,
              },
            ],
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('TEST Tajwid'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('TEST Tajwid'), findsOneWidget);
    expect(find.text('2 of 4 lessons completed'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('student profile shows assigned data and unavailable settings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: StudentProfileScreen(
          loadProfile: () async => {
            'full_name': 'Amina Example',
            'email': 'amina@example.test',
            'phone': '5551234567',
            'status': 'ACTIVE',
            'assigned_teachers': ['TEST Teacher'],
            'active_courses': [
              {'id': 'course-1', 'title': 'TEST Tajwid'},
            ],
          },
          loadReadingHistory: ({required limit, before}) async => {
            'sessions': [],
            'next_before': null,
          },
          logout: () async {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Amina Example'), findsOneWidget);
    expect(find.text('TEST Teacher'), findsOneWidget);
    expect(find.text('TEST Tajwid'), findsOneWidget);
    await tester.ensureVisible(find.text('Theme'));
    expect(find.text('Unavailable in this version'), findsWidgets);
    await tester.ensureVisible(find.text('Reading History'));
    await tester.tap(find.text('Reading History'));
    await tester.pumpAndSettle();
    expect(find.text('No reading recorded yet.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('student reading history shows the honest empty state', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: StudentReadingHistoryScreen(
          loadHistory: ({required limit, before}) async => {
            'sessions': [],
            'limit': limit,
            'next_before': null,
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No reading recorded yet.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('student reading history loads another page at phone width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final calls = <String?>[];
    await tester.pumpWidget(
      MaterialApp(
        home: StudentReadingHistoryScreen(
          loadHistory: ({required limit, before}) async {
            calls.add(before);
            if (before == null) {
              return {
                'sessions': [
                  {
                    'id': 'session-1',
                    'local_date': '2026-03-10',
                    'surah_number': 1,
                    'surah_english_name': 'The Opener',
                    'surah_arabic_name': 'الفاتحة',
                    'ayahs_read_count': 7,
                    'translation_ayahs_count': 4,
                    'duration_seconds': 75,
                  },
                ],
                'limit': limit,
                'next_before': 'page-cursor',
              };
            }
            return {
              'sessions': [
                {
                  'id': 'session-2',
                  'local_date': '2026-03-09',
                  'surah_number': 2,
                  'surah_english_name': 'The Cow',
                  'surah_arabic_name': 'البقرة',
                  'ayahs_read_count': 10,
                  'translation_ayahs_count': 0,
                  'duration_seconds': 120,
                },
              ],
              'limit': limit,
              'next_before': null,
            };
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Surah 1: The Opener'), findsOneWidget);
    expect(find.text('الفاتحة'), findsOneWidget);
    await tester.tap(find.text('Load more'));
    await tester.pumpAndSettle();

    expect(find.text('Surah 2: The Cow'), findsOneWidget);
    expect(find.text('البقرة'), findsOneWidget);
    expect(calls, [null, 'page-cursor']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('student notifications mark owned items read and open target', (
    tester,
  ) async {
    var isRead = false;
    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        home: StudentNotificationsScreen(
          loadNotifications: () async => {
            'unread_count': isRead ? 0 : 1,
            'notifications': [
              {
                'id': 'notification-1',
                'type': 'COURSE_APPLICATION_APPROVED',
                'title': 'Application approved',
                'body': 'Your course application was approved.',
                'target_type': 'APPLICATION',
                'target_id': 'application-1',
                'is_read': isRead,
                'created_at': '2026-03-10T12:00:00.000Z',
              },
            ],
          },
          markRead: (_) async {
            isRead = true;
          },
          onOpenNotification: (_) async {
            opened = true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Application approved'));
    await tester.pumpAndSettle();
    expect(opened, isTrue);
    expect(find.text('Mark all read'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('course catalog card shows teacher, seats, and Apply Now', (
    tester,
  ) async {
    var applied = false;
    final course = Course(
      id: 'course-id',
      title: 'TEST - Quran Reading',
      instructor: 'TEST Teacher',
      level: 'Beginner',
      duration: 'TEST only',
      category: 'TEST',
      description: 'A labelled test course.',
      instructorBio: '',
      students: 0,
      seatCapacity: 5,
      availableSeats: 5,
      icon: Icons.menu_book,
      lessons: const [],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [CourseCard(course: course, onTap: () => applied = true)],
          ),
        ),
      ),
    );

    expect(find.text('TEST - Quran Reading'), findsOneWidget);
    expect(find.text('TEST Teacher'), findsOneWidget);
    expect(find.text('5 seats left'), findsOneWidget);
    await tester.tap(find.text('Apply Now'));
    expect(applied, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('course application form validates required information', (
    tester,
  ) async {
    final course = Course(
      id: 'c2d6cbb6-50c0-4bdb-93ef-1b9cc9e6d5aa',
      title: 'TEST - Quran Reading',
      instructor: 'TEST Teacher',
      level: 'Beginner',
      duration: 'TEST only',
      category: 'TEST',
      description: 'A labelled test course.',
      instructorBio: '',
      students: 0,
      icon: Icons.menu_book,
      lessons: const [],
    );
    await tester.pumpWidget(
      MaterialApp(home: StudentCourseApplicationScreen(course: course)),
    );

    await tester.drag(find.byType(ListView), const Offset(0, -1200));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit Application'));
    await tester.pumpAndSettle();

    expect(find.text('Select your reading level.'), findsOneWidget);
    expect(find.text('Learning goals is required.'), findsOneWidget);
    expect(find.text('Preferred schedule is required.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

IconButton _buttonByTooltip(WidgetTester tester, String tooltip) =>
    tester.widget<IconButton>(
      find.byWidgetPredicate(
        (widget) => widget is IconButton && widget.tooltip == tooltip,
      ),
    );
