import 'package:flutter/material.dart';

import '../../services/api/api_auth_service.dart';
import '../../services/auth_service.dart';
import 'auth_screen.dart';

class AccountScreen extends StatefulWidget {
  final VoidCallback? onRoleChanged;

  const AccountScreen({super.key, this.onRoleChanged});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  late Future<Map<String, dynamic>?> _sessionFuture;

  @override
  void initState() {
    super.initState();
    _sessionFuture = ApiAuthService.instance.getCurrentSession();
  }

  Future<void> _openAuth(bool register) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => AuthScreen(startOnRegister: register),
      ),
    );

    if (!mounted) return;
    setState(() {
      _sessionFuture = ApiAuthService.instance.getCurrentSession();
    });
    widget.onRoleChanged?.call();
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    try {
      await AuthService.instance.signOut();
      if (!mounted) return;
      setState(() {
        _sessionFuture = ApiAuthService.instance.getCurrentSession();
      });
      widget.onRoleChanged?.call();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not sign out. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _sessionFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final account = snapshot.data;
        if (account != null && account['status'] == 'ACTIVE') {
          return _SignedInView(account: account, onSignOut: _signOut);
        }

        return _SignedOutView(
          onSignIn: () => _openAuth(false),
          onRegister: () => _openAuth(true),
        );
      },
    );
  }
}

class _SignedInView extends StatelessWidget {
  final Map<String, dynamic> account;
  final VoidCallback onSignOut;

  const _SignedInView({required this.account, required this.onSignOut});

  @override
  Widget build(BuildContext context) {
    final name = (account['full_name'] ?? '').toString();
    final email = (account['email'] ?? '').toString();
    final phone = (account['phone'] ?? '').toString();
    final role = (account['role'] ?? 'student').toString().toUpperCase();

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          CircleAvatar(
            radius: 44,
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            child: Icon(
              Icons.account_circle,
              size: 60,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            name,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(email, textAlign: TextAlign.center),
          if (phone.isNotEmpty) Text(phone, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              title: const Text('Account type'),
              trailing: Text(role),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Log out'),
              onTap: onSignOut,
            ),
          ),
        ],
      ),
    );
  }
}

class _SignedOutView extends StatelessWidget {
  final VoidCallback onSignIn;
  final VoidCallback onRegister;

  const _SignedOutView({required this.onSignIn, required this.onRegister});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.account_circle, size: 88, color: scheme.primary),
                  const SizedBox(height: 12),
                  Text(
                    'Sign in to your account',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'You can read the Quran without an account. '
                    'Sign in to follow courses and keep your learning profile.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: onSignIn,
                    child: const Text('Sign in'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: onRegister,
                    child: const Text('Create account'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
