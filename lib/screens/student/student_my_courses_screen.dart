import 'package:flutter/material.dart';

import '../../services/api/api_student_courses_service.dart';
import '../../widgets/section_title.dart';
import 'student_course_applications_screen.dart';
import 'student_course_details_screen.dart';

class StudentMyCoursesScreen extends StatefulWidget {
  const StudentMyCoursesScreen({super.key});

  @override
  State<StudentMyCoursesScreen> createState() => _StudentMyCoursesScreenState();
}

class _StudentMyCoursesScreenState extends State<StudentMyCoursesScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _courses = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final courses = await ApiStudentCoursesService.instance.getMyCourses();
      if (!mounted) return;
      setState(() {
        _courses = courses;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _openCourse(Map<String, dynamic> course) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            StudentCourseDetailsScreen(courseId: course['id'].toString()),
      ),
    );
    if (mounted) await _load();
  }

  Widget _courseCard(Map<String, dynamic> course) {
    final title = (course['title'] ?? 'Course').toString();
    final teacher = (course['teacher_name'] ?? 'Teacher assigned').toString();
    final completed = (course['completed_lessons'] as num?)?.toInt() ?? 0;
    final total = (course['total_lessons'] as num?)?.toInt() ?? 0;
    final progress = (course['progress'] as num?)?.toDouble() ?? 0;
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFE8E5DA)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: appInk,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text('Teacher: $teacher', style: const TextStyle(color: appMuted)),
            const SizedBox(height: 14),
            LinearProgressIndicator(
              value: progress.clamp(0, 1).toDouble(),
              color: appEmerald,
              backgroundColor: const Color(0xFFE8E5DA),
            ),
            const SizedBox(height: 7),
            Text(
              '$completed of $total lessons completed',
              style: const TextStyle(color: appMuted, fontSize: 12),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: () => _openCourse(course),
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const Text('Continue'),
                style: FilledButton.styleFrom(backgroundColor: appEmerald),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appCream,
      appBar: AppBar(
        backgroundColor: appCream,
        foregroundColor: appInk,
        title: const Text('My Courses'),
        actions: [
          IconButton(
            tooltip: 'My applications',
            onPressed: () {
              Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const StudentCourseApplicationsScreen(),
                ),
              );
            },
            icon: const Icon(Icons.history_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: appEmerald))
          : RefreshIndicator(
              onRefresh: _load,
              child: _error != null
                  ? ListView(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              Text(_error!, textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: _load,
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : _courses.isEmpty
                  ? ListView(
                      children: [
                        const Padding(
                          padding: EdgeInsets.fromLTRB(24, 32, 24, 8),
                          child: Text(
                            'No approved courses with an assigned teacher yet.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: appMuted),
                          ),
                        ),
                        Center(
                          child: TextButton(
                            onPressed: () {
                              Navigator.of(context).push<void>(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      const StudentCourseApplicationsScreen(),
                                ),
                              );
                            },
                            child: const Text('View application history'),
                          ),
                        ),
                      ],
                    )
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        const SectionTitle(
                          title: 'Your learning',
                          subtitle: 'Courses appear here after approval and teacher assignment.',
                        ),
                        const SizedBox(height: 14),
                        for (final course in _courses) ...[
                          _courseCard(course),
                          const SizedBox(height: 10),
                        ],
                      ],
                    ),
            ),
    );
  }
}
