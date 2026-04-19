import 'package:flutter/material.dart';
import '../../constants/app_colors.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 90, height: 90,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(Icons.quiz_rounded,
                color: AppColors.primary, size: 50),
            ),
            const SizedBox(height: 20),
            const Text('QuizLive',
              style: TextStyle(color: Colors.white,
                fontSize: 32, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text('Chargement...', style: TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 40),
            const CircularProgressIndicator(
              color: AppColors.primary, strokeWidth: 2),
          ],
        ),
      ),
    );
  }
}
