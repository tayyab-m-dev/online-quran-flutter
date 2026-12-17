import 'package:flutter/material.dart';

import '../../services/api/api_student_portal_service.dart';
import '../../theme/app_theme.dart';
import 'student_course_details_screen.dart';
import 'student_my_courses_screen.dart';

class StudentNotificationsScreen extends StatefulWidget {
  final Future<Map<String, dynamic>> Function()? loadNotifications;
  final Future<void> Function(String notificationId)? markRead;
  final Future<void> Function()? markAllRead;
  final Future<void> Function(Map<String, dynamic> notification)?
  onOpenNotification;

  const StudentNotificationsScreen({
    super.key,
    this.loadNotifications,
    this.markRead,
    this.markAllRead,
    this.onOpenNotification,
  });

  @override
  State<StudentNotificationsScreen> createState() =>
      _StudentNotificationsScreenState();
}

class _StudentNotificationsScreenState
    extends State<StudentNotificationsScreen> {
  bool _loading = true;
  bool _markingAll = false;
  String? _error;
  List<Map<String, dynamic>> _notifications = [];
  int _unreadCount = 0;
  final Set<String> _updating = {};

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
      final loader =
          widget.loadNotifications ??
          ApiStudentPortalService.instance.loadNotifications;
      final result = await loader();
      final values = result['notifications'];
      if (values is! List) {
        throw const FormatException(
          'The notifications response is incomplete.',
        );
      }
      if (!mounted) return;
      setState(() {
        _notifications = values
            .whereType<Map>()
            .map(Map<String, dynamic>.from)
            .toList();
        _unreadCount = _integer(result['unread_count']);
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

  int _integer(dynamic value) => value is num ? value.toInt() : 0;

  bool _isRead(dynamic value) =>
      value == true || value == 1 || value?.toString() == '1';

  String _date(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return 'Date unavailable';
    final local = date.toLocal();
    return '${local.day}/${local.month}/${local.year} '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _markAll() async {
    setState(() => _markingAll = true);
    try {
      final markAll =
          widget.markAllRead ??
          ApiStudentPortalService.instance.markAllNotificationsRead;
      await markAll();
      await _load();
    } catch (error) {
      if (!mounted) return;
      _message(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _markingAll = false);
    }
  }

  Future<void> _open(Map<String, dynamic> notification) async {
    final id = (notification['id'] ?? '').toString();
    if (id.isEmpty) return;
    setState(() => _updating.add(id));
    try {
      final markRead =
          widget.markRead ??
          ApiStudentPortalService.instance.markNotificationRead;
      await markRead(id);
      if (!mounted) return;
      setState(() {
        notification['is_read'] = true;
        if (_unreadCount > 0) _unreadCount--;
      });
      final handler = widget.onOpenNotification;
      if (handler != null) {
        await handler(notification);
      } else {
        await _navigate(notification);
      }
      if (mounted) await _load();
    } catch (error) {
      if (mounted) {
        _message(error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _updating.remove(id));
    }
  }

  Future<void> _navigate(Map<String, dynamic> notification) async {
    final targetType = (notification['target_type'] ?? '').toString();
    final targetId = (notification['target_id'] ?? '').toString();
    if (targetType == 'COURSE' && targetId.isNotEmpty) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => StudentCourseDetailsScreen(courseId: targetId),
        ),
      );
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const StudentMyCoursesScreen()),
    );
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.ivory,
    appBar: AppBar(
      title: const Text('Notifications'),
      actions: [
        if (_unreadCount > 0)
          TextButton(
            onPressed: _loading || _markingAll ? null : _markAll,
            child: _markingAll
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Mark all read',
                    style: TextStyle(color: Colors.white),
                  ),
          ),
      ],
    ),
    body: _loading
        ? const Center(
            child: CircularProgressIndicator(color: AppColors.emerald),
          )
        : _error != null
        ? _errorState()
        : _notifications.isEmpty
        ? _emptyState()
        : RefreshIndicator(
            onRefresh: _load,
            color: AppColors.emerald,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800),
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  itemCount: _notifications.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final notification = _notifications[index];
                    final id = (notification['id'] ?? '').toString();
                    final isRead = _isRead(notification['is_read']);
                    final updating = _updating.contains(id);
                    return Card(
                      color: isRead
                          ? AppColors.ivoryLight
                          : const Color(0xFFFFF3CE),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: CircleAvatar(
                          backgroundColor: AppColors.emerald.withValues(
                            alpha: 0.1,
                          ),
                          child: Icon(
                            _icon((notification['type'] ?? '').toString()),
                            color: AppColors.emerald,
                          ),
                        ),
                        title: Text(
                          (notification['title'] ?? 'Notification').toString(),
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (notification['body'] ?? '').toString(),
                                style: const TextStyle(color: AppColors.muted),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _date(notification['created_at']),
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        trailing: updating
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.emerald,
                                ),
                              )
                            : Icon(
                                isRead
                                    ? Icons.chevron_right_rounded
                                    : Icons.circle,
                                color: isRead
                                    ? AppColors.muted
                                    : AppColors.gold,
                                size: isRead ? 22 : 10,
                              ),
                        onTap: updating ? null : () => _open(notification),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
  );

  IconData _icon(String type) {
    if (type.contains('REJECTED')) return Icons.info_outline_rounded;
    if (type.contains('TEACHER')) return Icons.school_outlined;
    return Icons.menu_book_outlined;
  }

  Widget _errorState() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _error ?? 'Notifications are unavailable.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ],
      ),
    ),
  );

  Widget _emptyState() => RefreshIndicator(
    onRefresh: _load,
    color: AppColors.emerald,
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: const [
        SizedBox(height: 150),
        Icon(
          Icons.notifications_none_rounded,
          size: 52,
          color: AppColors.muted,
        ),
        SizedBox(height: 12),
        Text(
          'You have no notifications yet.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.muted),
        ),
      ],
    ),
  );
}
