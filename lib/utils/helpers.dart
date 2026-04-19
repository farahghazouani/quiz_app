import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class Helpers {
  /// Affiche un SnackBar stylisé
  static void showSnackBar(
    BuildContext context,
    String message, {
    bool isError = false,
    bool isSuccess = false,
  }) {
    final color = isError
        ? AppColors.error
        : isSuccess
            ? AppColors.success
            : AppColors.cardDark;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  /// Formate les secondes en mm:ss
  static String formatDuration(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  /// Génère les initiales depuis un nom
  static String initials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  /// Couleur de rang pour le podium
  static Color rankColor(int rank) {
    switch (rank) {
      case 1: return AppColors.gold;
      case 2: return const Color(0xFFC0C0C0); // argent
      case 3: return const Color(0xFFCD7F32); // bronze
      default: return AppColors.textMuted;
    }
  }

  /// Emoji de rang
  static String rankEmoji(int rank) {
    switch (rank) {
      case 1: return '🥇';
      case 2: return '🥈';
      case 3: return '🥉';
      default: return '#$rank';
    }
  }
}