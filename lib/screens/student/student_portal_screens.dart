import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class StudentPortalComingSoonScreen extends StatelessWidget {
  final String title;

  const StudentPortalComingSoonScreen({super.key, required this.title});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.ivory,
    appBar: AppBar(title: Text(title)),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.hourglass_bottom_rounded,
              size: 48,
              color: AppColors.emerald,
            ),
            const SizedBox(height: 12),
            Text(
              '$title is coming soon',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
