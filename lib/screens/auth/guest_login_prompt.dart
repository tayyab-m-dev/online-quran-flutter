import 'package:flutter/material.dart';

import '../../services/api/api_auth_service.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../theme/ornaments.dart';
import 'auth_screen.dart';

enum _GuestPromptAction { signIn, register, continueReading }

Future<bool> requireSignedIn(BuildContext context) async {
  if (AuthService.instance.currentUser != null ||
      await ApiAuthService.instance.getCurrentRole() != null) {
    return true;
  }
  if (!context.mounted) return false;

  final action = await showModalBottomSheet<_GuestPromptAction>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.ivory,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    clipBehavior: Clip.antiAlias,
    builder: (_) => const _GuestLoginSheet(),
  );
  if (!context.mounted ||
      action == null ||
      action == _GuestPromptAction.continueReading) {
    return false;
  }

  final signedIn = await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      builder: (_) => AuthScreen(
        startOnRegister: action == _GuestPromptAction.register,
      ),
    ),
  );
  return signedIn == true;
}

class _GuestLoginSheet extends StatelessWidget {
  const _GuestLoginSheet();

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: SingleChildScrollView(
      key: const Key('guest-login-prompt-scroll'),
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const TilawaMark(size: 64),
                const SizedBox(height: 18),
                const Text(
                  'Create your free Tilawa account to track your Quran journey.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.emerald,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () =>
                        Navigator.pop(context, _GuestPromptAction.signIn),
                    child: const Text('Sign In'),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: AppColors.ink,
                    ),
                    onPressed: () =>
                        Navigator.pop(context, _GuestPromptAction.register),
                    child: const Text('Create Account'),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(
                      context,
                      _GuestPromptAction.continueReading,
                    ),
                    child: const Text('Continue Reading'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
