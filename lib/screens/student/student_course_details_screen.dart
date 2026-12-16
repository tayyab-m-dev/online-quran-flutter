import 'package:flutter/material.dart';

import '../../services/api/api_student_courses_service.dart';
import '../../widgets/section_title.dart';

class StudentCourseDetailsScreen extends StatefulWidget {
  final String courseId;

  const StudentCourseDetailsScreen({super.key, required this.courseId});

  @override
  State<StudentCourseDetailsScreen> createState() =>
      _StudentCourseDetailsScreenState();
}

class _StudentCourseDetailsScreenState
    extends State<StudentCourseDetailsScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _course;
  final Set<String> _updatingLessons = {};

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
      final course = await ApiStudentCoursesService.instance.getCourseDetails(
        widget.courseId,
      );
      if (!mounted) return;
      setState(() {
        _course = course;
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

  Future<void> _updateLesson(String lessonId, String status) async {
    setState(() => _updatingLessons.add(lessonId));
    try {
      await ApiStudentCoursesService.instance.updateLessonStatus(
        courseId: widget.courseId,
        lessonId: lessonId,
        status: status,
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _updatingLessons.remove(lessonId));
    }
  }

  String _date(dynamic value) {
    final parsed = DateTime.tryParse(value?.toString() ?? '');
    if (parsed == null) return 'Time unavailable';
    final local = parsed.toLocal();
    return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'IN_PROGRESS':
        return 'In Progress';
      case 'COMPLETED':
        return 'Completed';
      default:
        return 'Not Started';
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'COMPLETED':
        return appEmerald;
      case 'IN_PROGRESS':
        return const Color(0xFF9A6A08);
      default:
        return appMuted;
    }
  }

  Widget _section(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(title: title),
        const SizedBox(height: 10),
        ...children,
      ],
    );
  }

  Widget _buildCourse(Map<String, dynamic> course) {
    final lessons = List<Map<String, dynamic>>.from(
      course['lessons'] ?? const [],
    );
    final syllabus = List<Map<String, dynamic>>.from(
      course['syllabus'] ?? const [],
    );
    final schedule = List<Map<String, dynamic>>.from(
      course['schedule'] ?? const [],
    );
    final announcements = List<Map<String, dynamic>>.from(
      course['announcements'] ?? const [],
    );
    final progress = (course['progress'] as num?)?.toDouble() ?? 0;
    final total = (course['total_lessons'] as num?)?.toInt() ?? 0;
    final completed = (course['completed_lessons'] as num?)?.toInt() ?? 0;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: appEmerald,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                (course['category'] ?? 'COURSE').toString().toUpperCase(),
                style: const TextStyle(
                  color: appGold,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                (course['title'] ?? 'Course').toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              LinearProgressIndicator(
                value: progress.clamp(0, 1),
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
                color: appGold,
                backgroundColor: Colors.white.withValues(alpha: 0.2),
              ),
              const SizedBox(height: 8),
              Text(
                '$completed of $total lessons completed',
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        _section('Your Teacher', [
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: appCream,
                child: Icon(Icons.person_rounded, color: appEmerald),
              ),
              title: Text((course['teacher_name'] ?? 'Teacher').toString()),
              subtitle: const Text('Assigned course teacher'),
            ),
          ),
        ]),
        const SizedBox(height: 18),
        _section('Course Description', [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                (course['description'] ?? '').toString().trim().isEmpty
                    ? 'No course description has been added.'
                    : course['description'].toString(),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 18),
        _section(
          'Syllabus',
          syllabus.isEmpty
              ? [
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('The teacher has not added a syllabus yet.'),
                    ),
                  ),
                ]
              : [
                  for (final item in syllabus)
                    Card(
                      child: ListTile(
                        leading: const Icon(
                          Icons.menu_book_rounded,
                          color: appEmerald,
                        ),
                        title: Text((item['title'] ?? '').toString()),
                        subtitle: (item['description'] ?? '').toString().isEmpty
                            ? null
                            : Text(item['description'].toString()),
                      ),
                    ),
                ],
        ),
        const SizedBox(height: 18),
        _section(
          'Lessons',
          lessons.isEmpty
              ? [
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No lessons have been added yet.'),
                    ),
                  ),
                ]
              : [
                  for (final lesson in lessons)
                    Card(
                      child: ListTile(
                        leading: Icon(
                          lesson['status'] == 'COMPLETED'
                              ? Icons.check_circle_rounded
                              : lesson['status'] == 'IN_PROGRESS'
                              ? Icons.play_circle_outline_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: _statusColor(
                            (lesson['status'] ?? '').toString(),
                          ),
                        ),
                        title: Text((lesson['title'] ?? '').toString()),
                        subtitle: Text(
                          (lesson['description'] ?? '').toString().isEmpty
                              ? _statusLabel(
                                  (lesson['status'] ?? '').toString(),
                                )
                              : '${lesson['description']}\n${_statusLabel((lesson['status'] ?? '').toString())}',
                        ),
                        isThreeLine: (lesson['description'] ?? '')
                            .toString()
                            .isNotEmpty,
                        trailing:
                            _updatingLessons.contains(lesson['id'].toString())
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : DropdownButton<String>(
                                value: (lesson['status'] ?? 'NOT_STARTED')
                                    .toString(),
                                underline: const SizedBox.shrink(),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'NOT_STARTED',
                                    child: Text('Not Started'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'IN_PROGRESS',
                                    child: Text('In Progress'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'COMPLETED',
                                    child: Text('Completed'),
                                  ),
                                ],
                                onChanged: (status) {
                                  if (status != null) {
                                    _updateLesson(
                                      lesson['id'].toString(),
                                      status,
                                    );
                                  }
                                },
                              ),
                      ),
                    ),
                ],
        ),
        const SizedBox(height: 18),
        _section(
          'Schedule',
          schedule.isEmpty
              ? [
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No class sessions are scheduled yet.'),
                    ),
                  ),
                ]
              : [
                  for (final item in schedule)
                    Card(
                      child: ListTile(
                        leading: const Icon(
                          Icons.calendar_month_rounded,
                          color: appEmerald,
                        ),
                        title: Text((item['title'] ?? 'Class').toString()),
                        subtitle: Text(
                          '${_date(item['scheduled_start'])} – ${_date(item['scheduled_end'])}',
                        ),
                      ),
                    ),
                ],
        ),
        const SizedBox(height: 18),
        _section(
          'Announcements',
          announcements.isEmpty
              ? [
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No announcements yet.'),
                    ),
                  ),
                ]
              : [
                  for (final item in announcements)
                    Card(
                      child: ListTile(
                        leading: const Icon(
                          Icons.campaign_outlined,
                          color: appEmerald,
                        ),
                        title: Text((item['title'] ?? '').toString()),
                        subtitle: Text(
                          '${item['content'] ?? ''}\n${_date(item['created_at'])}',
                        ),
                        isThreeLine: true,
                      ),
                    ),
                ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final course = _course;
    return Scaffold(
      backgroundColor: appCream,
      appBar: AppBar(
        backgroundColor: appCream,
        foregroundColor: appInk,
        title: Text((course?['title'] ?? 'Course Details').toString()),
        actions: [
          IconButton(
            tooltip: 'Refresh course',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: appEmerald))
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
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
            )
          : course == null
          ? const Center(child: Text('Course details unavailable.'))
          : _buildCourse(course),
    );
  }
}
