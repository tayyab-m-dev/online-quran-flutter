import 'package:flutter/material.dart';

import '../../services/api/api_student_courses_service.dart';
import '../../widgets/section_title.dart';

class StudentCourseApplicationsScreen extends StatefulWidget {
  const StudentCourseApplicationsScreen({super.key});

  @override
  State<StudentCourseApplicationsScreen> createState() =>
      _StudentCourseApplicationsScreenState();
}

class _StudentCourseApplicationsScreenState
    extends State<StudentCourseApplicationsScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _applications = [];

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
      final applications = await ApiStudentCoursesService.instance
          .getApplications();
      if (!mounted) return;
      setState(() {
        _applications = applications;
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

  String _date(dynamic value) {
    final parsed = DateTime.tryParse(value?.toString() ?? '');
    if (parsed == null) return 'Date unavailable';
    final local = parsed.toLocal();
    return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
  }

  String _label(String event) {
    switch (event) {
      case 'SUBMITTED':
        return 'Application submitted';
      case 'APPROVED':
        return 'Application approved';
      case 'REJECTED':
        return 'Application rejected';
      default:
        return event.replaceAll('_', ' ').toLowerCase();
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'APPROVED':
        return appEmerald;
      case 'REJECTED':
        return Colors.red.shade700;
      default:
        return const Color(0xFF9A6A08);
    }
  }

  Widget _applicationCard(Map<String, dynamic> application) {
    final history = List<Map<String, dynamic>>.from(
      application['history'] ?? const [],
    );
    final status = (application['status'] ?? '').toString().toUpperCase();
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
              (application['course_title'] ?? 'Course').toString(),
              style: const TextStyle(
                color: appInk,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Chip(
                  label: Text(status),
                  labelStyle: TextStyle(
                    color: _statusColor(status),
                    fontWeight: FontWeight.w700,
                  ),
                  backgroundColor: _statusColor(status).withValues(alpha: 0.1),
                  side: BorderSide.none,
                  visualDensity: VisualDensity.compact,
                ),
                Text(
                  'Submitted ${_date(application['submitted_at'])}',
                  style: const TextStyle(color: appMuted, fontSize: 12),
                ),
              ],
            ),
            const Divider(height: 24),
            const Text(
              'Application history',
              style: TextStyle(fontWeight: FontWeight.w700, color: appInk),
            ),
            if (history.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'No status updates yet.',
                  style: TextStyle(color: appMuted),
                ),
              )
            else
              ...history.map(
                (event) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: Icon(
                    event['event_type'] == 'APPROVED'
                        ? Icons.check_circle_outline
                        : event['event_type'] == 'REJECTED'
                        ? Icons.cancel_outlined
                        : Icons.schedule_rounded,
                    color: _statusColor((event['event_type'] ?? '').toString()),
                  ),
                  title: Text(_label((event['event_type'] ?? '').toString())),
                  subtitle: Text(_date(event['created_at'])),
                ),
              ),
            if (status == 'PENDING')
              const Text(
                'Your application is awaiting review.',
                style: TextStyle(color: appMuted, fontSize: 12),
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
        title: const Text('My Applications'),
        actions: [
          IconButton(
            tooltip: 'Refresh applications',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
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
                  : _applications.isEmpty
                  ? ListView(
                      children: const [
                        Padding(
                          padding: EdgeInsets.all(32),
                          child: Text(
                            'No course applications yet.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: appMuted),
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _applications.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, index) =>
                          _applicationCard(_applications[index]),
                    ),
            ),
    );
  }
}
