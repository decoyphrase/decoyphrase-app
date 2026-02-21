import 'package:flutter/material.dart';

/// Terminal/Hacker-style dark theme color palette
class AppColors {
  AppColors._();

  // Background colors
  static const Color background = Color(0xFF2B2B2B); // Main canvas
  static const Color surface = Color(0xFF3C3C3C); // Sidebar & panels
  static const Color inputBg = Color(0xFF1E1E1E); // Input fields

  // Text colors
  static const Color textPrimary = Color(0xFFE0E0E0); // Main text
  static const Color textSecondary = Color(0xFFAAAAAA); // Labels
  static const Color accent = Color(0xFFFFFFFF); // Highlights

  // UI elements
  static const Color border = Color(0xFF4A4A4A); // Table borders
  static const Color divider = Color(0xFF3A3A3A); // Dividers

  // Status colors
  static const Color success = Color(0xFF4CAF50);
  static const Color error = Color(0xFFE57373);
  static const Color warning = Color(0xFFFFB74D);
  static const Color info = Color(0xFF64B5F6);

  // Interactive states
  static const Color hover = Color(0xFF454545);
  static const Color selected = Color(0xFF505050);
  static const Color disabled = Color(0xFF666666);
}
