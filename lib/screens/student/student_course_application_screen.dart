import 'package:flutter/material.dart';

import '../../services/api/api_student_courses_service.dart';
import '../../widgets/course_card.dart';
import '../../widgets/section_title.dart';
import 'student_course_applications_screen.dart';

class StudentCourseApplicationScreen extends StatefulWidget {
  final Course course;

  const StudentCourseApplicationScreen({super.key, required this.course});

  @override
  State<StudentCourseApplicationScreen> createState() =>
      _StudentCourseApplicationScreenState();
}

class _StudentCourseApplicationScreenState
    extends State<StudentCourseApplicationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _goalsController = TextEditingController();
  final _scheduleController = TextEditingController();
  final _messageController = TextEditingController();
  String? _readingLevel;
  String? _error;
  bool _submitting = false;

  @override
  void dispose() {
    _goalsController.dispose();
    _scheduleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final courseId = widget.course.id;
    if (courseId == null || courseId.isEmpty) {
      setState(() => _error = 'This course is missing its ID.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ApiStudentCoursesService.instance.submitApplication(
        courseId: courseId,
        readingLevel: _readingLevel!,
        learningGoals: _goalsController.text.trim(),
        preferredSchedule: _scheduleController.text.trim(),
        message: _messageController.text.trim(),
      );
      if (!mounted) return;
      await Navigator.of(context).pushReplacement<void, void>(
        MaterialPageRoute(
          builder: (_) => const StudentCourseApplicationsScreen(),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String? _requiredText(String? value, String label, int limit) {
    if (value == null || value.trim().isEmpty) return '$label is required.';
    if (value.trim().length > limit) {
      return '$label must be $limit characters or fewer.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final course = widget.course;
    return Scaffold(
      backgroundColor: appCream,
      appBar: AppBar(
        backgroundColor: appCream,
        foregroundColor: appInk,
        title: const Text('Apply for Course'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  course.title,
                  style: const TextStyle(
                    color: appInk,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  course.description,
                  style: const TextStyle(color: appMuted),
                ),
                const SizedBox(height: 24),
                const SectionTitle(
                  title: 'Tell us about your learning',
                  subtitle: 'Your teacher will use this to plan your course.',
                ),
                const SizedBox(height: 18),
                DropdownButtonFormField<String>(
                  initialValue: _readingLevel,
                  decoration: const InputDecoration(
                    labelText: 'Current reading level',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'Beginner',
                      child: Text('Beginner'),
                    ),
                    DropdownMenuItem(
                      value: 'Intermediate',
                      child: Text('Intermediate'),
                    ),
                    DropdownMenuItem(
                      value: 'Advanced',
                      child: Text('Advanced'),
                    ),
                    DropdownMenuItem(
                      value: 'Not sure',
                      child: Text('Not sure'),
                    ),
                  ],
                  validator: (value) =>
                      value == null ? 'Select your reading level.' : null,
                  onChanged: (value) => setState(() => _readingLevel = value),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _goalsController,
                  maxLines: 3,
                  maxLength: 2000,
                  decoration: const InputDecoration(
                    labelText: 'Learning goals',
                    hintText: 'What would you like to learn?',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                  validator: (value) =>
                      _requiredText(value, 'Learning goals', 2000),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _scheduleController,
                  maxLines: 2,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    labelText: 'Preferred schedule',
                    hintText: 'Days and times that work for you',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                  validator: (value) =>
                      _requiredText(value, 'Preferred schedule', 500),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _messageController,
                  maxLines: 3,
                  maxLength: 2000,
                  decoration: const InputDecoration(
                    labelText: 'Message (optional)',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: _submitting ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: appEmerald,
                    minimumSize: const Size.fromHeight(52),
                  ),
                  child: _submitting
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Submit Application'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
