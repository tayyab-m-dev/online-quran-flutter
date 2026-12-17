import 'package:flutter/material.dart';

import '../../services/api/api_auth_service.dart';
import '../../services/api/api_student_portal_service.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import 'student_notifications_screen.dart';
import 'student_reading_history_screen.dart';

class StudentProfileScreen extends StatefulWidget {
  final Future<Map<String, dynamic>> Function()? loadProfile;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic>)?
  updateProfile;
  final Future<void> Function({
    required String currentPassword,
    required String newPassword,
  })?
  changePassword;
  final Future<void> Function()? logout;
  final VoidCallback? onLoggedOut;
  final StudentReadingHistoryLoader? loadReadingHistory;

  const StudentProfileScreen({
    super.key,
    this.loadProfile,
    this.updateProfile,
    this.changePassword,
    this.logout,
    this.onLoggedOut,
    this.loadReadingHistory,
  });

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
  Map<String, dynamic>? _profile;
  bool _loading = true;
  String? _error;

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
          widget.loadProfile ?? ApiStudentPortalService.instance.loadProfile;
      final profile = await loader();
      if (!mounted) return;
      setState(() {
        _profile = profile;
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

  Future<void> _editProfile() async {
    final profile = _profile;
    if (profile == null) return;
    final name = TextEditingController(
      text: (profile['full_name'] ?? '').toString(),
    );
    final phone = TextEditingController(
      text: (profile['phone'] ?? '').toString(),
    );
    final formKey = GlobalKey<FormState>();
    final updates = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit profile'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Full name'),
                validator: (value) =>
                    (value ?? '').trim().length < 2 ? 'Enter your name.' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone (optional)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(context, {
                'full_name': name.text.trim(),
                'phone': phone.text.trim(),
              });
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    name.dispose();
    phone.dispose();
    if (updates == null || !mounted) return;

    try {
      final update =
          widget.updateProfile ??
          ApiStudentPortalService.instance.updateProfile;
      await update(updates);
      await _load();
      if (!mounted) return;
      _message('Profile updated.');
    } catch (error) {
      if (!mounted) return;
      _message(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _changePassword() async {
    final currentPassword = TextEditingController();
    final newPassword = TextEditingController();
    final confirmPassword = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final values = await showDialog<(String, String)>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change password'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: currentPassword,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Current password',
                  ),
                  validator: (value) => (value ?? '').isEmpty
                      ? 'Enter your current password.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: newPassword,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'New password'),
                  validator: (value) => (value ?? '').length < 8
                      ? 'Use at least 8 characters.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: confirmPassword,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm new password',
                  ),
                  validator: (value) => value != newPassword.text
                      ? 'Passwords do not match.'
                      : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(context, (currentPassword.text, newPassword.text));
            },
            child: const Text('Change'),
          ),
        ],
      ),
    );
    currentPassword.dispose();
    newPassword.dispose();
    confirmPassword.dispose();
    if (values == null || !mounted) return;

    try {
      final change =
          widget.changePassword ??
          ApiStudentPortalService.instance.changePassword;
      await change(currentPassword: values.$1, newPassword: values.$2);
      if (!mounted) return;
      _message('Password changed successfully.');
    } catch (error) {
      if (!mounted) return;
      _message(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _contactSupport() async {
    final controller = TextEditingController();
    final message = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Contact support'),
        content: TextField(
          controller: controller,
          minLines: 3,
          maxLines: 5,
          maxLength: 1000,
          decoration: const InputDecoration(hintText: 'How can we help?'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) Navigator.pop(context, text);
            },
            child: const Text('Send'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (message == null || !mounted) return;
    try {
      final result = await ApiAuthService.instance.contactSupport(message);
      if (mounted) _message(result);
    } catch (error) {
      if (mounted) {
        _message(error.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You can sign in again at any time.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final logout = widget.logout ?? AuthService.instance.signOut;
      await logout();
      widget.onLoggedOut?.call();
    } catch (error) {
      if (mounted) {
        _message(error.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _openNotifications() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const StudentNotificationsScreen(),
      ),
    );
  }

  void _openReadingHistory() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            StudentReadingHistoryScreen(loadHistory: widget.loadReadingHistory),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(title: const Text('Profile')),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.emerald),
            )
          : _error != null
          ? _errorState()
          : _profile == null
          ? _errorState()
          : _content(_profile!),
    );
  }

  Widget _errorState() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _error ?? 'Profile data is unavailable.',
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

  Widget _content(Map<String, dynamic> profile) {
    final name = (profile['full_name'] ?? 'Student').toString();
    final email = (profile['email'] ?? '').toString();
    final phone = (profile['phone'] ?? '').toString();
    final avatar = (profile['avatar_url'] ?? '').toString();
    final teacherNames = profile['assigned_teachers'] is List
        ? (profile['assigned_teachers'] as List)
              .map((value) => value.toString())
              .toList()
        : <String>[];
    final courses = profile['active_courses'] is List
        ? (profile['active_courses'] as List)
              .whereType<Map>()
              .map(Map<String, dynamic>.from)
              .toList()
        : <Map<String, dynamic>>[];

    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.emerald,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 32),
            children: [
              Card(
                color: AppColors.ivoryLight,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 42,
                        backgroundColor: AppColors.goldSoft,
                        backgroundImage: avatar.isEmpty
                            ? null
                            : NetworkImage(avatar),
                        child: avatar.isEmpty
                            ? const Icon(
                                Icons.person_rounded,
                                size: 44,
                                color: AppColors.emerald,
                              )
                            : null,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        email,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.muted),
                      ),
                      if (phone.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          phone,
                          style: const TextStyle(color: AppColors.muted),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Chip(
                        label: Text((profile['status'] ?? 'ACTIVE').toString()),
                        avatar: const Icon(
                          Icons.verified_user_rounded,
                          color: AppColors.emerald,
                          size: 18,
                        ),
                        backgroundColor: const Color(0xFFE5F0E9),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _sectionTitle('Learning'),
              Card(
                color: AppColors.ivoryLight,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.school_outlined,
                        color: AppColors.emerald,
                      ),
                      title: const Text('Assigned teacher'),
                      subtitle: Text(
                        teacherNames.isEmpty
                            ? 'No teacher assigned yet.'
                            : teacherNames.join(', '),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.menu_book_outlined,
                        color: AppColors.emerald,
                      ),
                      title: const Text('Active courses'),
                      subtitle: Text(
                        courses.isEmpty
                            ? 'No active courses yet.'
                            : courses
                                  .map((course) => course['title'])
                                  .join(', '),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.history_rounded,
                        color: AppColors.emerald,
                      ),
                      title: const Text('Reading History'),
                      subtitle: const Text('Review your recorded sessions.'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: _openReadingHistory,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _sectionTitle('Settings'),
              Card(
                color: AppColors.ivoryLight,
                child: Column(
                  children: [
                    _setting(
                      icon: Icons.edit_outlined,
                      title: 'Edit profile',
                      onTap: _editProfile,
                    ),
                    _setting(
                      icon: Icons.lock_outline_rounded,
                      title: 'Change password',
                      onTap: _changePassword,
                    ),
                    _setting(
                      icon: Icons.notifications_none_rounded,
                      title: 'Notifications',
                      onTap: _openNotifications,
                    ),
                    _setting(
                      icon: Icons.language_rounded,
                      title: 'Language',
                      unavailable: true,
                    ),
                    _setting(
                      icon: Icons.palette_outlined,
                      title: 'Theme',
                      unavailable: true,
                    ),
                    _setting(
                      icon: Icons.privacy_tip_outlined,
                      title: 'Privacy',
                      unavailable: true,
                    ),
                    _setting(
                      icon: Icons.help_outline_rounded,
                      title: 'Help and support',
                      onTap: _contactSupport,
                    ),
                    _setting(
                      icon: Icons.logout_rounded,
                      title: 'Log out',
                      onTap: _logout,
                      isLast: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
    child: Text(
      title,
      style: const TextStyle(
        color: AppColors.ink,
        fontWeight: FontWeight.w800,
        fontSize: 16,
      ),
    ),
  );

  Widget _setting({
    required IconData icon,
    required String title,
    VoidCallback? onTap,
    bool unavailable = false,
    bool isLast = false,
  }) => Column(
    children: [
      ListTile(
        enabled: !unavailable,
        leading: Icon(
          icon,
          color: unavailable ? AppColors.muted : AppColors.emerald,
        ),
        title: Text(title),
        subtitle: unavailable
            ? const Text('Unavailable in this version')
            : null,
        trailing: unavailable
            ? const Text(
                'Unavailable',
                style: TextStyle(color: AppColors.muted, fontSize: 11),
              )
            : const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
      if (!isLast) const Divider(height: 1, indent: 56),
    ],
  );
}
