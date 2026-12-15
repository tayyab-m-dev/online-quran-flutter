import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

const Color _green = AppTheme.forestGreen;
const Color _cream = AppTheme.warmCream;
const Color _gold = AppTheme.softGold;
const Color _text = AppTheme.textDark;
const Color _muted = AppTheme.textMuted;

class TeacherProfileScreen extends StatefulWidget {
  final VoidCallback onLogout;

  const TeacherProfileScreen({
    super.key,
    required this.onLogout,
  });

  @override
  State<TeacherProfileScreen> createState() =>
      _TeacherProfileScreenState();
}

class _TeacherProfileScreenState extends State<TeacherProfileScreen> {
  final String _name = 'Muhammad Tayyab';
  final String _email = 'teacher@quran.com';
  final String _phone = '+92 300 1234567';
  final String _qualification = 'M.A. Islamic Studies';
  final String _experience = '5 years';
  final String _bio =
      'Dedicated Quran teacher helping students improve recitation, '
      'understand Tajweed, and build a consistent connection with the Quran.';

  final List<String> _subjects = [
    'Quran Reading',
    'Tajweed',
    'Hifz',
    'Arabic Basics',
  ];

  Future<void> _confirmLogout() async {
    final bool? shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _cream,
          title: const Text(
            'Logout',
            style: TextStyle(color: _green, fontWeight: FontWeight.bold),
          ),
          content: const Text(
            'Are you sure you want to log out?',
            style: TextStyle(color: _text),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel', style: TextStyle(color: _muted)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _green,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );

    if (shouldLogout == true && mounted) {
      // Clear every pushed teacher screen first, so Back can never
      // return to a logged-in screen after logout.
      Navigator.of(context).popUntil((route) => route.isFirst);
      widget.onLogout();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _cream,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildProfileHero(),
                        const SizedBox(height: 25),
                        _buildSectionHeading(
                          'Personal Information',
                          'Your teacher account details',
                        ),
                        const SizedBox(height: 14),
                        _buildPersonalInfo(),
                        const SizedBox(height: 25),
                        _buildSectionHeading(
                          'Teaching Subjects',
                          'Areas you teach at Online Quran Academy',
                        ),
                        const SizedBox(height: 14),
                        _buildSubjects(),
                        const SizedBox(height: 25),
                        _buildSectionHeading(
                          'Teaching Overview',
                          'A snapshot of your teaching activity',
                        ),
                        const SizedBox(height: 14),
                        _buildTeachingOverview(),
                        const SizedBox(height: 25),
                        _buildSectionHeading(
                          'About Me',
                          'Your teaching philosophy',
                        ),
                        const SizedBox(height: 14),
                        _buildBioCard(),
                        const SizedBox(height: 24),
                        _buildLogoutButton(),
                        const SizedBox(height: 18),
                        _buildInfoNote(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFE9E8DF)),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: _green,
            ),
          ),
          const SizedBox(width: 4),
          Container(
            height: 44,
            width: 44,
            decoration: BoxDecoration(
              color: _green,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.menu_book_rounded,
              color: Colors.white,
              size: 25,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Online Quran Academy',
                  style: TextStyle(
                    color: _green,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'TEACHER PORTAL',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 10,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: _cream,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'MY PROFILE',
              style: TextStyle(
                color: _green,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileHero() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: _green,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Container(
            height: 94,
            width: 94,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: _gold, width: 3),
            ),
            child: const Icon(
              Icons.person_rounded,
              color: _green,
              size: 55,
            ),
          ),
          const SizedBox(height: 15),
          Text(
            _name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Quran & Islamic Studies Teacher',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.18),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.verified_rounded,
                  color: _gold,
                  size: 17,
                ),
                SizedBox(width: 7),
                Text(
                  'Teacher Account',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeading(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _green,
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            color: _muted,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildPersonalInfo() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFFECE9DF)),
      ),
      child: Column(
        children: [
          _buildInfoRow(
            Icons.email_outlined,
            'Email address',
            _email,
          ),
          const Divider(height: 25, color: Color(0xFFECE9DF)),
          _buildInfoRow(
            Icons.phone_outlined,
            'Phone number',
            _phone,
          ),
          const Divider(height: 25, color: Color(0xFFECE9DF)),
          _buildInfoRow(
            Icons.school_outlined,
            'Qualification',
            _qualification,
          ),
          const Divider(height: 25, color: Color(0xFFECE9DF)),
          _buildInfoRow(
            Icons.workspace_premium_outlined,
            'Experience',
            _experience,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(
      IconData icon,
      String label,
      String value,
      ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 40,
          width: 40,
          decoration: BoxDecoration(
            color: _cream,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: _green, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                value,
                style: const TextStyle(
                  color: _text,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSubjects() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: _subjects.map((subject) {
        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 11,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: const Color(0xFFE5E2D7)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: _green,
                size: 17,
              ),
              const SizedBox(width: 7),
              Text(
                subject,
                style: const TextStyle(
                  color: _text,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildTeachingOverview() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth < 400 ? 2 : 3;
        const spacing = 10.0;
        final cardWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        final stats = [
          {
            'label': 'Students',
            'value': '48',
            'icon': Icons.people_alt_rounded,
          },
          {
            'label': 'Courses',
            'value': '4',
            'icon': Icons.menu_book_rounded,
          },
          {
            'label': 'Experience',
            'value': _experience,
            'icon': Icons.workspace_premium_rounded,
          },
        ];

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: stats.map((stat) {
            return Container(
              width: cardWidth,
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(17),
                border: Border.all(color: const Color(0xFFECE9DF)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    stat['icon'] as IconData,
                    color: _green,
                    size: 22,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    stat['value'] as String,
                    style: const TextStyle(
                      color: _text,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    stat['label'] as String,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildBioCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFFECE9DF)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.format_quote_rounded,
            color: _gold,
            size: 28,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _bio,
              style: const TextStyle(
                color: _text,
                fontSize: 13,
                height: 1.7,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _confirmLogout,
        icon: const Icon(Icons.logout_rounded),
        label: const Text('Logout'),
        style: ElevatedButton.styleFrom(
          backgroundColor: _green,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoNote() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFFF0EEE4),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: _green,
            size: 20,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Demo mode: this profile is read-only and uses sample data. Authentication and database storage are not connected.',
              style: TextStyle(
                color: _text,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}