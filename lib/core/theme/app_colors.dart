import 'package:flutter/material.dart';

class AppColors {
  // Brand Palette
  static const Color darkCharcoal = Color(0xFF1F242E); // #1F242E
  static const Color primaryBlue = Color(0xFF3B82F6);  // #3B82F6
  static const Color lightBlue = Color(0xFF60A5FA);    // #60A5FA
  static const Color paleSky = Color(0xFF93C5FD);      // #93C5FD
  static const Color offWhite = Color(0xFFF3F4F6);     // #F3F4F6

  // Solid Neutral Surface & Border Colors (Clean Anti-Slop, High Contrast)
  static const Color surfaceLight = Colors.white;
  static const Color surfaceDark = Color(0xFF282F3C);
  static const Color borderLight = Color(0xFFE5E7EB);  // Gray 200
  static const Color borderDark = Color(0xFF374151);   // Gray 700
  static const Color subtleLight = Color(0xFFF9FAFB);  // Gray 50
  static const Color subtleDark = Color(0xFF232935);   // Dark surface container
  static const Color mutedTextLight = Color(0xFF6B7280); // Gray 500
  static const Color mutedTextDark = Color(0xFF9CA3AF);  // Gray 400

  // Status & Priority Colors (PRD 5.4 & 10.4)
  static const Color expired = Color(0xFFEF4444);      // Red
  static const Color expiringSoon = Color(0xFFF59E0B);  // Amber
  static const Color safe = Color(0xFF10B981);          // Emerald Green
  static const Color info = Color(0xFF3B82F6);          // Info Blue

  // Category Accent Colors
  static const Color foodAndBeverage = Color(0xFFF97316);
  static const Color skincareAndBeauty = Color(0xFFEC4899);
  static const Color household = Color(0xFF8B5CF6);
  static const Color personalCare = Color(0xFF14B8A6);
  static const Color other = Color(0xFF64748B);
}
