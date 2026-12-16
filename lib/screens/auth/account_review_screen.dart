import 'package:flutter/material.dart';

import '../../services/api/api_auth_service.dart';
import '../../theme/app_theme.dart';

class AccountReviewScreen extends StatefulWidget {
  final Map<String, dynamic> initialAccount;
  final VoidCallback onApproved;
  final Future<void> Function() onLogout;

  const AccountReviewScreen({
    super.key,
    required this.initialAccount,
    required this.onApproved,
    required this.onLogout,
  });

  @override
  State<AccountReviewScreen> createState() => _AccountReviewScreenState();
}

class _AccountReviewScreenState extends State<AccountReviewScreen> {
  late Map<String, dynamic> _account;
  bool _checking = false;
  bool _submittingSupport = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _account = widget.initialAccount;
  }

  String get _status =>
      (_account['status'] ?? 'PENDING').toString().toUpperCase();

  String _submittedDate() {
    final value = _account['submitted_at']?.toString();
    final date = value == null ? null : DateTime.tryParse(value)?.toLocal();
    if (date == null) return 'Date unavailable';
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Future<void> _checkStatus() async {
    setState(() {
      _checking = true;
      _error = null;
    });

    try {
      final account = await ApiAuthService.instance.refreshCurrentSession();
      if (!mounted) return;
      if (account['status'] == 'ACTIVE') {
        widget.onApproved();
        return;
      }
      setState(() {
        _account = account;
        _checking = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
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
          maxLines: 6,
          maxLength: 2000,
          decoration: const InputDecoration(
            hintText: 'How can we help with your account?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Send'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (message == null || !mounted) return;
    if (message.trim().length < 10) {
      setState(() => _error = 'Please enter at least 10 characters.');
      return;
    }

    setState(() {
      _submittingSupport = true;
      _error = null;
    });
    try {
      final confirmation = await ApiAuthService.instance.contactSupport(
        message,
      );
      if (!mounted) return;
      setState(() => _submittingSupport = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(confirmation)));
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submittingSupport = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final rejected = _status == 'REJECTED';
    final name = (_account['full_name'] ?? '').toString();

    return Scaffold(
      backgroundColor: AppColors.ivory,
      appBar: AppBar(
        title: Text(rejected ? 'Account status' : 'Approval pending'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        rejected
                            ? Icons.info_outline_rounded
                            : Icons.hourglass_top_rounded,
                        color: rejected
                            ? Colors.red.shade700
                            : AppColors.emerald,
                        size: 52,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        rejected
                            ? 'Your account was not approved'
                            : 'Your account is pending approval',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (name.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(name, textAlign: TextAlign.center),
                      ],
                      const SizedBox(height: 20),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Status'),
                        trailing: Text(
                          _status,
                          style: const TextStyle(
                            color: AppColors.emerald,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Submitted'),
                        trailing: Text(_submittedDate()),
                      ),
                      if (rejected) ...[
                        const SizedBox(height: 8),
                        const Text(
                          'Reason',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          (_account['rejection_reason'] ?? '')
                                  .toString()
                                  .isEmpty
                              ? 'No reason was provided. Contact support for help.'
                              : _account['rejection_reason'].toString(),
                        ),
                      ] else ...[
                        const SizedBox(height: 8),
                        const Text(
                          'We have received your application. You can continue '
                          'reading the Quran while our team reviews your account.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _checking ? null : _checkStatus,
                        child: _checking
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Check status'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: _submittingSupport ? null : _contactSupport,
                        child: _submittingSupport
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Contact support'),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: widget.onLogout,
                        child: const Text('Log out'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
