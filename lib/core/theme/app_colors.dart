import 'package:flutter/material.dart';

class AppColors {
  // Brand Palette
  static const Color darkCharcoal = Color(0xFF1F242E); // #1F242E
  static const Color primaryBlue = Color(0xFF3B82F6);  // #3B82F6
  static const Color lightBlue = Color(0xFF60A5FA);    // #60A5FA
  static const Color paleSky = Color(0xFF93C5FD);      // #93C5FD
  static const Color offWhite = Color(0xFFF3F4F6);     // #F3F4F6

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
