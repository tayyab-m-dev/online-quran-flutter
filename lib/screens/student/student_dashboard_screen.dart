import 'package:flutter/material.dart';

import '../../models/quran_models.dart';
import '../../services/api/api_student_service.dart';
import '../../services/quran_repository.dart';
import '../../theme/app_theme.dart';
import '../auth/guest_login_prompt.dart';
import '../quran/bookmarks_screen.dart';
import '../quran/surah_reader_screen.dart';
import 'student_course_details_screen.dart';
import 'student_portal_screens.dart';

class StudentDashboardScreen extends StatefulWidget {
  final VoidCallback onOpenQuran;
  final VoidCallback onOpenCourses;
  final VoidCallback onOpenMyCourses;
  final VoidCallback onOpenProgress;
  final VoidCallback onOpenProfile;
  final Future<void> Function()? onOpenNotifications;
  final Future<int> Function()? loadUnreadCount;
  final Future<Map<String, dynamic>> Function()? loadDashboard;

  const StudentDashboardScreen({
    super.key,
    required this.onOpenQuran,
    required this.onOpenCourses,
    required this.onOpenMyCourses,
    required this.onOpenProgress,
    required this.onOpenProfile,
    this.onOpenNotifications,
    this.loadUnreadCount,
    this.loadDashboard,
  });

  @override
  State<StudentDashboardScreen> createState() => _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends State<StudentDashboardScreen> {
  late Future<Map<String, dynamic>> _dashboardFuture;
  int? _unreadCount;
  bool _notificationCountFailed = false;

  @override
  void initState() {
    super.initState();
    _dashboardFuture = _fetchDashboard();
    _loadUnreadCount();
  }

  Future<void> _loadUnreadCount() async {
    final loader = widget.loadUnreadCount;
    if (loader == null) return;
    try {
      final count = await loader();
      if (!mounted) return;
      setState(() {
        _unreadCount = count;
        _notificationCountFailed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _unreadCount = null;
        _notificationCountFailed = true;
      });
    }
  }

  Future<void> _openNotifications() async {
    final open = widget.onOpenNotifications;
    if (open == null) {
      _openComingSoon('Notifications');
      return;
    }
    await open();
    await _loadUnreadCount();
  }

  Future<Map<String, dynamic>> _fetchDashboard() =>
      widget.loadDashboard?.call() ??
      ApiStudentService.instance.loadDashboard();

  Future<void> _reload() async {
    final next = _fetchDashboard();
    setState(() {
      _dashboardFuture = next;
    });
    try {
      await next;
    } catch (_) {
      // FutureBuilder renders the explicit error state.
    }
  }

  Map<String, dynamic> _map(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: SafeArea(
        child: FutureBuilder<Map<String, dynamic>>(
          future: _dashboardFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.emerald),
              );
            }
            if (snapshot.hasError || !snapshot.hasData) {
              return _DashboardError(onRetry: _reload);
            }

            final dashboard = snapshot.data!;
            return RefreshIndicator(
              color: AppColors.emerald,
              onRefresh: _reload,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 980),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 28),
                    children: [
                      _header(_map(dashboard['profile'])),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _stats(_map(dashboard['stats'])),
                            const SizedBox(height: 22),
                            _continueReading(
                              _map(dashboard['continue_reading']),
                            ),
                            const SizedBox(height: 22),
                            _dailyGoal(_map(dashboard['daily_goal'])),
                            const SizedBox(height: 22),
                            _weeklyStreak(
                              _map(dashboard['streak']),
                              _map(dashboard['stats']),
                            ),
                            const SizedBox(height: 22),
                            _myCourses(_courseList(dashboard['courses'])),
                            const SizedBox(height: 22),
                            _quickAccess(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _courseList(dynamic value) {
    if (value is! List) return <Map<String, dynamic>>[];
    return value.whereType<Map>().map(Map<String, dynamic>.from).toList();
  }

  Widget _header(Map<String, dynamic> profile) {
    final name = (profile['full_name'] ?? '').toString().trim();
    final avatarUrl = (profile['avatar_url'] ?? '').toString();

    return Container(
      color: AppColors.emerald,
      padding: const EdgeInsets.fromLTRB(18, 18, 10, 20),
      child: Row(
        children: [
          ClipOval(
            child: SizedBox(
              width: 54,
              height: 54,
              child: avatarUrl.isEmpty
                  ? const ColoredBox(
                      color: Colors.white24,
                      child: Icon(Icons.person, color: Colors.white, size: 32),
                    )
                  : Image.network(
                      avatarUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const ColoredBox(
                        color: Colors.white24,
                        child: Icon(
                          Icons.person,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Assalamu Alaikum',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  name.isEmpty ? 'Student' : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: _notificationCountFailed
                ? 'Notifications (unread count unavailable)'
                : 'Notifications',
            onPressed: _openNotifications,
            icon: Badge(
              isLabelVisible: (_unreadCount ?? 0) > 0,
              label: Text((_unreadCount ?? 0) > 99 ? '99+' : '$_unreadCount'),
              child: const Icon(
                Icons.notifications_none_rounded,
                color: AppColors.gold,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Profile',
            onPressed: widget.onOpenProfile,
            icon: const Icon(Icons.person_outline_rounded, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _stats(Map<String, dynamic> stats) {
    final values = <(String, String, IconData)>[
      (
        'Current Streak',
        '${_int(stats['current_streak'])} days',
        Icons.local_fire_department_rounded,
      ),
      (
        'Total Reading',
        '${_int(stats['total_ayahs_read'])} ayahs',
        Icons.menu_book_rounded,
      ),
      (
        'Active Courses',
        '${_int(stats['active_courses'])}',
        Icons.school_rounded,
      ),
      (
        'Completed Lessons',
        '${_int(stats['completed_lessons'])}',
        Icons.check_circle_outline_rounded,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 660 ? 4 : 2;
        final spacing = 12.0;
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final (label, value, icon) in values)
              SizedBox(
                width: width,
                child: _StatCard(label: label, value: value, icon: icon),
              ),
          ],
        );
      },
    );
  }

  Widget _continueReading(Map<String, dynamic> reading) {
    final hasReading = reading.isNotEmpty;
    final surahNumber = _int(reading['surah_number']);
    final lastAyah = _int(reading['last_ayah']);
    final totalAyahs = _int(reading['total_ayahs']);
    final progress = _double(reading['progress']).clamp(0.0, 1.0).toDouble();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.emerald,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'CONTINUE READING',
            style: TextStyle(
              color: AppColors.gold,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            hasReading
                ? (reading['surah_name'] ?? 'Surah $surahNumber').toString()
                : 'Start your reading journey',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hasReading
                ? 'Last Ayah $lastAyah of $totalAyahs'
                : 'Your last-read position will appear here.',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.82)),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: hasReading ? progress : 0,
              minHeight: 8,
              color: AppColors.gold,
              backgroundColor: Colors.white24,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.gold,
              foregroundColor: AppColors.emeraldDeep,
            ),
            onPressed: hasReading
                ? () => _resumeReading(surahNumber, lastAyah)
                : widget.onOpenQuran,
            child: Text(
              hasReading ? 'Resume' : 'Open Quran',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _resumeReading(int surahNumber, int ayahNumber) async {
    try {
      final surahs = await QuranRepository.instance.load();
      if (!mounted || surahNumber < 1 || surahNumber > surahs.length) return;
      final Surah surah = surahs[surahNumber - 1];
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => SurahReaderScreen(
            surah: surah,
            initialVerse: ayahNumber.clamp(1, surah.totalVerses).toInt(),
          ),
        ),
      );
      if (mounted) await _reload();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open your last-read Ayah.')),
      );
    }
  }

  Widget _dailyGoal(Map<String, dynamic> goal) {
    final type = goal['type']?.toString();
    final target = _int(goal['target']);
    final ayahsToday = _int(goal['ayahs_read_today']);
    final listeningSeconds = _int(goal['listening_seconds_today']);
    final translations = _int(goal['translation_ayahs_today']);
    final progressValue = goal['progress'] is num
        ? _double(goal['progress']).clamp(0.0, 1.0).toDouble()
        : null;
    final hasGoal = type != null && target > 0;
    final targetLabel = switch (type) {
      'AYAHS_COUNT' => '$target ayahs',
      'TIME_MINUTES' => '$target min',
      'PAGES_COUNT' => '$target pages',
      _ => 'No daily goal set',
    };
    final completed = goal['completed'] == true;
    final isDefaultGoal = goal['is_default'] == true;
    final listeningLabel = listeningSeconds >= 60
        ? '${listeningSeconds ~/ 60} min'
        : '$listeningSeconds sec';

    return _SectionCard(
      title: 'Daily Goal',
      trailing: Icon(
        completed ? Icons.check_circle : Icons.circle_outlined,
        color: completed ? AppColors.emerald : AppColors.muted,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            hasGoal
                ? 'Target: $targetLabel${isDefaultGoal ? ' (default)' : ''}'
                : targetLabel,
            style: const TextStyle(
              color: AppColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (type == 'PAGES_COUNT') ...[
            const SizedBox(height: 5),
            const Text(
              'Page goals are not tracked yet.',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Ayahs read today'),
              Text(
                '$ayahsToday',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progressValue ?? 0,
              minHeight: 9,
              color: AppColors.emerald,
              backgroundColor: AppColors.border,
            ),
          ),
          if (!hasGoal) ...[
            const SizedBox(height: 6),
            const Text(
              'Set a goal to see your daily progress.',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 18,
            runSpacing: 8,
            children: [
              _MetricLabel(
                icon: Icons.headphones_rounded,
                label: 'Listening $listeningLabel',
              ),
              _MetricLabel(
                icon: Icons.translate_rounded,
                label: 'Translation $translations ayahs',
              ),
              if (completed)
                const _MetricLabel(
                  icon: Icons.check_circle,
                  label: 'Goal completed',
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _weeklyStreak(
    Map<String, dynamic> streak,
    Map<String, dynamic> stats,
  ) {
    final days = _courseList(streak['days']);
    final current = _int(streak['current'] ?? stats['current_streak']);
    final longest = _int(streak['longest'] ?? stats['longest_streak']);

    return _SectionCard(
      title: 'Weekly Streak',
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [for (final day in days) _StreakDay(day: day)],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _streakMetric('Current', current)),
              const SizedBox(width: 12),
              Expanded(child: _streakMetric('Longest', longest)),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Every ayah you read builds a steady habit.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _streakMetric(String label, int value) => Container(
    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
    decoration: BoxDecoration(
      color: AppColors.ivory,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Text(
      '$label streak  $value days',
      textAlign: TextAlign.center,
      style: const TextStyle(fontWeight: FontWeight.w700),
    ),
  );

  Widget _myCourses(List<Map<String, dynamic>> courses) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const _SectionHeading(title: 'My Courses'),
            TextButton(
              onPressed: widget.onOpenCourses,
              child: const Text('Browse'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (courses.isEmpty)
          const _EmptyCard(message: 'No active courses yet.'),
        for (final course in courses)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _CourseCard(
              course: course,
              onContinue: () {
                final courseId = course['id']?.toString();
                if (courseId == null || courseId.isEmpty) return;
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        StudentCourseDetailsScreen(courseId: courseId),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _quickAccess() {
    final items = <(IconData, String, VoidCallback)>[
      (Icons.menu_book_rounded, 'Quran', widget.onOpenQuran),
      (Icons.school_rounded, 'My Courses', widget.onOpenMyCourses),
      (
        Icons.assignment_outlined,
        'Assignments',
        () => _openComingSoon('Assignments'),
      ),
      (
        Icons.description_outlined,
        'My Reports',
        () => _openComingSoon('My Reports'),
      ),
      (Icons.insights_rounded, 'Progress', widget.onOpenProgress),
      (Icons.bookmark_outline_rounded, 'Bookmarks', _openBookmarks),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeading(title: 'Quick Access'),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 660 ? 6 : 3;
            final spacing = 10.0;
            final width =
                (constraints.maxWidth - spacing * (columns - 1)) / columns;
            return Wrap(
              key: const ValueKey<String>('dashboard-stats'),
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final (icon, label, action) in items)
                  SizedBox(
                    width: width,
                    child: _QuickAccessTile(
                      icon: icon,
                      label: label,
                      onTap: action,
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Future<void> _openBookmarks() async {
    if (!await requireSignedIn(context) || !mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const BookmarksScreen()),
    );
  }

  void _openComingSoon(String title) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => StudentPortalComingSoonScreen(title: title),
      ),
    );
  }

  int _int(dynamic value) => value is num ? value.toInt() : 0;
  double _double(dynamic value) => value is num ? value.toDouble() : 0;
}

class _DashboardError extends StatelessWidget {
  final Future<void> Function() onRetry;

  const _DashboardError({required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 42,
            color: AppColors.muted,
          ),
          const SizedBox(height: 12),
          const Text(
            'Could not load your dashboard.',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text(
            'Check your connection and try again.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    ),
  );
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 112),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
    decoration: BoxDecoration(
      color: AppColors.ivoryLight,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: AppColors.emerald, size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.ink,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
      ],
    ),
  );
}

class _SectionHeading extends StatelessWidget {
  final String title;

  const _SectionHeading({required this.title});

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: const TextStyle(
      color: AppColors.ink,
      fontSize: 18,
      fontWeight: FontWeight.w800,
    ),
  );
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? trailing;

  const _SectionCard({required this.title, required this.child, this.trailing});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.ivoryLight,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            trailing ?? const SizedBox.shrink(),
          ],
        ),
        const SizedBox(height: 12),
        child,
      ],
    ),
  );
}

class _MetricLabel extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetricLabel({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 17, color: AppColors.emerald),
      const SizedBox(width: 5),
      Text(
        label,
        style: const TextStyle(
          color: AppColors.ink,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );
}

class _StreakDay extends StatelessWidget {
  final Map<String, dynamic> day;

  const _StreakDay({required this.day});

  @override
  Widget build(BuildContext context) {
    final date = DateTime.tryParse((day['date'] ?? '').toString());
    final qualified = day['qualified'] == true;
    final isToday = day['is_today'] == true;
    final dayLabel = date == null
        ? '-'
        : const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][date.weekday - 1];
    return Column(
      children: [
        Text(
          dayLabel,
          style: const TextStyle(color: AppColors.muted, fontSize: 11),
        ),
        const SizedBox(height: 6),
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: qualified ? AppColors.gold : AppColors.ivory,
            border: Border.all(
              color: isToday ? AppColors.emerald : AppColors.border,
              width: isToday ? 2 : 1,
            ),
          ),
          alignment: Alignment.center,
          child: Icon(
            qualified ? Icons.check_rounded : Icons.circle_outlined,
            size: qualified ? 18 : 13,
            color: qualified ? AppColors.emeraldDeep : AppColors.muted,
          ),
        ),
      ],
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final String message;

  const _EmptyCard({required this.message});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.ivoryLight,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.border),
    ),
    child: Text(
      message,
      textAlign: TextAlign.center,
      style: const TextStyle(color: AppColors.muted),
    ),
  );
}

class _CourseCard extends StatelessWidget {
  final Map<String, dynamic> course;
  final VoidCallback onContinue;

  const _CourseCard({required this.course, required this.onContinue});

  @override
  Widget build(BuildContext context) {
    final title = (course['title'] ?? '').toString();
    final teacher = (course['teacher_name'] ?? '').toString();
    final completed = course['completed_lessons'] is num
        ? (course['completed_lessons'] as num).toInt()
        : 0;
    final total = course['total_lessons'] is num
        ? (course['total_lessons'] as num).toInt()
        : 0;
    final progress = course['progress'] is num
        ? (course['progress'] as num).toDouble().clamp(0.0, 1.0).toDouble()
        : 0.0;
    final nextTitle = (course['next_class_title'] ?? '').toString();
    final nextClass = _classTime(course['next_class_start']);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.ivoryLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            teacher.isEmpty ? 'Teacher not assigned' : teacher,
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: progress,
            color: AppColors.emerald,
            backgroundColor: AppColors.border,
          ),
          const SizedBox(height: 6),
          Text(
            '$completed of $total lessons completed',
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 8),
          Text(
            nextTitle.isEmpty || nextClass == null
                ? 'No upcoming class'
                : 'Next: $nextTitle · $nextClass',
            style: const TextStyle(color: AppColors.ink, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: onContinue,
              child: const Text('Continue'),
            ),
          ),
        ],
      ),
    );
  }

  String? _classTime(dynamic value) {
    if (value is! String || value.isEmpty) return null;
    final date = DateTime.tryParse(value)?.toLocal();
    if (date == null) return null;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final suffix = date.hour < 12 ? 'AM' : 'PM';
    return '${months[date.month - 1]} ${date.day}, $hour:$minute $suffix';
  }
}

class _QuickAccessTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickAccessTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(16),
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 102),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.ivoryLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: AppColors.emerald, size: 27),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );
}
