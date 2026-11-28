import 'package:flutter/material.dart';

class PaperclipTheme {
  static const background = Color(0xFF0F1012);
  static const surface = Color(0xFF17181B);
  static const surfaceAlt = Color(0xFF1F2125);
  static const foreground = Color(0xFFE8E9EC);
  static const muted = Color(0xFF9DA1AA);
  static const border = Color(0xFF2B2E34);
  static const primary = Color(0xFF8B5CF6);
  static const success = Color(0xFF4ADE80);
  static const info = Color(0xFF60A5FA);
  static const warning = Color(0xFFFBBF24);
  static const danger = Color(0xFFF87171);
  static const violet = Color(0xFFA78BFA);
  static const neutral = Color(0xFF94A3B8);

  static ThemeData dark() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.dark(
        primary: primary,
        onPrimary: Colors.white,
        surface: surface,
        onSurface: foreground,
        error: danger,
      ),
      scaffoldBackgroundColor: background,
      appBarTheme: const AppBarTheme(
        backgroundColor: surface,
        foregroundColor: foreground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      listTileTheme: const ListTileThemeData(
        dense: true,
        textColor: foreground,
        iconColor: muted,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceAlt,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: primary, width: 2),
        ),
        hintStyle: const TextStyle(color: muted),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: primary),
      ),
      dividerTheme: const DividerThemeData(color: border, space: 1),
    );
  }

  static Color statusColor(String status) {
    switch (status) {
      case 'done':
      case 'completed':
      case 'succeeded':
      case 'achieved':
      case 'approved':
      case 'active':
        return success;
      case 'running':
        return const Color(0xFF22D3EE);
      case 'paused':
      case 'idle':
      case 'pending':
        return warning;
      case 'failed':
      case 'error':
      case 'rejected':
      case 'blocked':
        return danger;
      case 'todo':
        return info;
      case 'in_progress':
        return const Color(0xFF818CF8);
      case 'in_review':
        return violet;
      default:
        return neutral;
    }
  }
}
