import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import 'teacher_assignments_screen.dart';
import 'teacher_attendance_screen.dart';
import 'teacher_courses_screen.dart';
import 'teacher_profile_screen.dart';
import 'teacher_students_screen.dart';

const Color teacherGreen = AppTheme.forestGreen;
const Color teacherCream = AppTheme.warmCream;
const Color teacherGold = AppTheme.softGold;
const Color teacherText = AppTheme.textDark;
const Color teacherMuted = AppTheme.textMuted;

class TeacherDashboardScreen extends StatelessWidget {
  final VoidCallback onLogout;

  const TeacherDashboardScreen({
    super.key,
    required this.onLogout,
  });

  static const List<Map<String, String>> todayClasses = [
    {
      'title': 'Quran Reading - Level 1',
      'time': '09:00 AM - 09:45 AM',
      'students': '12 students',
      'icon': 'book',
    },
    {
      'title': 'Tajweed Fundamentals',
      'time': '11:00 AM - 11:45 AM',
      'students': '8 students',
      'icon': 'school',
    },
    {
      'title': 'Hifz Practice',
      'time': '02:00 PM - 02:45 PM',
      'students': '10 students',
      'icon': 'menu_book',
    },
  ];

  static const List<Map<String, String>> recentActivities = [
    {
      'title': 'Assignment submitted',
      'subtitle': 'Ayesha Khan submitted Tajweed Practice',
      'time': '10 minutes ago',
      'icon': 'assignment',
    },
    {
      'title': 'Student progress updated',
      'subtitle': 'Muhammad Ali completed a lesson',
      'time': '35 minutes ago',
      'icon': 'trending_up',
    },
    {
      'title': 'New class scheduled',
      'subtitle': 'Quran Reading - Level 1',
      'time': '1 hour ago',
      'icon': 'event',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: teacherCream,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(context),
                  const SizedBox(height: 24),

                  _buildWelcomeCard(),
                  const SizedBox(height: 24),

                  const _SectionHeading(
                    title: 'Your Overview',
                    subtitle:
                    'A quick look at your teaching activity',
                  ),
                  const SizedBox(height: 14),

                  _buildStatistics(),
                  const SizedBox(height: 28),

                  const _SectionHeading(
                    title: 'Teacher Tools',
                    subtitle: 'Manage your teaching activities',
                  ),
                  const SizedBox(height: 14),

                  _buildToolsGrid(context),

                  const SizedBox(height: 28),

                  const _SectionHeading(
                    title: "Today's Classes",
                    subtitle: 'Your scheduled teaching sessions',
                  ),
                  const SizedBox(height: 14),

                  ...todayClasses.map(
                        (item) => _buildClassCard(context, item),
                  ),

                  const SizedBox(height: 28),

                  const _SectionHeading(
                    title: 'Recent Activity',
                    subtitle:
                    'The latest updates from your students',
                  ),
                  const SizedBox(height: 14),

                  _buildRecentActivity(),

                  const SizedBox(height: 24),
                  _buildFooter(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Teacher tool cards: icon, title, short description, green/gold styling.
  Widget _buildToolsGrid(BuildContext context) {
    final tools = <_ToolData>[
      _ToolData(
        title: 'Students',
        description: 'View and search your learners',
        icon: Icons.groups_outlined,
        builder: () => const TeacherStudentsScreen(),
      ),
      _ToolData(
        title: 'Courses',
        description: 'Browse your active courses',
        icon: Icons.menu_book_outlined,
        builder: () => const TeacherCoursesScreen(),
      ),
      _ToolData(
        title: 'Attendance',
        description: 'Mark and review attendance',
        icon: Icons.fact_check_outlined,
        builder: () => const TeacherAttendanceScreen(),
      ),
      _ToolData(
        title: 'Assignments',
        description: 'Track submissions and grading',
        icon: Icons.assignment_outlined,
        builder: () => const TeacherAssignmentsScreen(),
      ),
      _ToolData(
        title: 'My Profile',
        description: 'Your account and details',
        icon: Icons.person_outline,
        builder: () => TeacherProfileScreen(onLogout: onLogout),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final int columns = constraints.maxWidth >= 600 ? 3 : 2;
        final double itemWidth =
            (constraints.maxWidth - (columns - 1) * 12) / columns;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: tools.map((tool) {
            return SizedBox(
              width: itemWidth,
              child: _buildTeacherTool(context, tool),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildTeacherTool(BuildContext context, _ToolData tool) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => tool.builder()),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFEAE6DA)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: teacherGreen,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(tool.icon, color: teacherGold, size: 24),
              ),
              const SizedBox(height: 14),
              Text(
                tool.title,
                style: const TextStyle(
                  color: teacherGreen,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                tool.description,
                style: const TextStyle(
                  color: teacherMuted,
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              const Icon(
                Icons.arrow_forward_rounded,
                color: teacherGold,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: teacherGreen,
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(
            Icons.mosque_outlined,
            color: Colors.white,
            size: 27,
          ),
        ),
        const SizedBox(width: 12),

        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Online Quran System',
                style: TextStyle(
                  color: teacherGreen,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Teacher Portal',
                style: TextStyle(
                  color: teacherMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),

        IconButton(
          tooltip: 'Notifications',
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('You are all caught up!'),
              ),
            );
          },
          icon: const Icon(
            Icons.notifications_none_rounded,
            color: teacherGreen,
            size: 28,
          ),
        ),

        IconButton(
          tooltip: 'Logout',
          onPressed: () => _confirmLogout(context),
          icon: const Icon(
            Icons.logout_rounded,
            color: teacherGreen,
            size: 24,
          ),
        ),

        CircleAvatar(
          backgroundColor: teacherGreen.withValues(alpha: 0.12),
          child: const Icon(
            Icons.person_outline_rounded,
            color: teacherGreen,
          ),
        ),
      ],
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final bool? shouldLogout = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: teacherCream,
          title: const Text(
            'Logout',
            style: TextStyle(
              color: teacherGreen,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            'Are you sure you want to log out?',
            style: TextStyle(color: teacherText),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text(
                'Cancel',
                style: TextStyle(color: teacherMuted),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: teacherGreen,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );

    if (shouldLogout == true && context.mounted) {
      onLogout();
    }
  }

  Widget _buildWelcomeCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: teacherGreen,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: teacherGreen.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -12,
            top: -12,
            child: Icon(
              Icons.auto_awesome,
              size: 105,
              color: Colors.white.withValues(alpha: 0.07),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Text(
                  'TEACHER DASHBOARD',
                  style: TextStyle(
                    color: Color(0xFFE9D19A),
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const SizedBox(height: 18),

              const Text(
                'Assalamu Alaikum,',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 5),

              const Text(
                'Ustadh Abdullah 👋',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              const Text(
                'Every lesson is an opportunity to inspire a love for the Quran.',
                style: TextStyle(
                  color: Color(0xFFE5EDE7),
                  fontSize: 13,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 20),

              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    color: teacherGold,
                    size: 17,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _todayDate(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatistics() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final int columns =
        constraints.maxWidth >= 600 ? 4 : 2;

        final double itemWidth =
            (constraints.maxWidth - (columns - 1) * 12) /
                columns;

        const items = [
          _StatData(
            title: 'Students',
            value: '30',
            detail: 'Enrolled learners',
            icon: Icons.groups_2_outlined,
            color: teacherGreen,
          ),
          _StatData(
            title: 'Active Courses',
            value: '4',
            detail: 'Currently teaching',
            icon: Icons.menu_book_rounded,
            color: Color(0xFFB48627),
          ),
          _StatData(
            title: 'Assignments',
            value: '5',
            detail: 'Awaiting review',
            icon: Icons.assignment_outlined,
            color: Color(0xFF5274A0),
          ),
          _StatData(
            title: 'Classes Today',
            value: '3',
            detail: 'Scheduled sessions',
            icon: Icons.calendar_month_outlined,
            color: Color(0xFF8B6850),
          ),
        ];

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: items.map((item) {
            return SizedBox(
              width: itemWidth,
              child: _StatisticsCard(data: item),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildClassCard(
      BuildContext context,
      Map<String, String> item,
      ) {
    final IconData icon = switch (item['icon']) {
      'school' => Icons.school_outlined,
      'menu_book' => Icons.menu_book_rounded,
      _ => Icons.book_outlined,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFEAE6DA),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFF0F3EB),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: teacherGreen,
              size: 25,
            ),
          ),
          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['title']!,
                  style: const TextStyle(
                    color: teacherText,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item['time']!,
                  style: const TextStyle(
                    color: teacherMuted,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  item['students']!,
                  style: const TextStyle(
                    color: teacherGreen,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          IconButton(
            tooltip: 'Class details',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '${item['title']} details are coming soon.',
                  ),
                ),
              );
            },
            icon: const Icon(
              Icons.arrow_forward_ios_rounded,
              color: teacherGreen,
              size: 17,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentActivity() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFEAE6DA),
        ),
      ),
      child: Column(
        children: recentActivities.asMap().entries.map((entry) {
          final item = entry.value;
          final bool isLast =
              entry.key == recentActivities.length - 1;

          final IconData icon = switch (item['icon']) {
            'trending_up' => Icons.trending_up_rounded,
            'event' => Icons.event_outlined,
            _ => Icons.assignment_outlined,
          };

          return Padding(
            padding: EdgeInsets.only(
              bottom: isLast ? 0 : 20,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F3EB),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    color: teacherGreen,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item['title']!,
                        style: const TextStyle(
                          color: teacherText,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item['subtitle']!,
                        style: const TextStyle(
                          color: teacherMuted,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item['time']!,
                        style: const TextStyle(
                          color: teacherGold,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildFooter() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'Made with care for Quran education',
          style: TextStyle(
            color: teacherMuted,
            fontSize: 11,
          ),
        ),
      ),
    );
  }

  String _todayDate() {
    final now = DateTime.now();

    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${months[now.month - 1]} ${now.day}, ${now.year}';
  }
}

class _SectionHeading extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionHeading({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: teacherGreen,
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(
            color: teacherMuted,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _StatData {
  final String title;
  final String value;
  final String detail;
  final IconData icon;
  final Color color;

  const _StatData({
    required this.title,
    required this.value,
    required this.detail,
    required this.icon,
    required this.color,
  });
}

class _StatisticsCard extends StatelessWidget {
  final _StatData data;

  const _StatisticsCard({
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFEAE6DA),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: data.color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              data.icon,
              color: data.color,
              size: 22,
            ),
          ),
          const SizedBox(height: 16),

          Text(
            data.value,
            style: const TextStyle(
              color: teacherGreen,
              fontSize: 27,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),

          Text(
            data.title,
            style: const TextStyle(
              color: teacherText,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),

          Text(
            data.detail,
            style: const TextStyle(
              color: teacherMuted,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolData {
  final String title;
  final String description;
  final IconData icon;
  final Widget Function() builder;

  const _ToolData({
    required this.title,
    required this.description,
    required this.icon,
    required this.builder,
  });
}