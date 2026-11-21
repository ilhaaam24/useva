import 'package:flutter/material.dart';

class AppColors {
  // Brand Palette (Useva Minimalist Tonal System)
  static const Color darkCharcoal = Color(0xFF141820); // Deep slate canvas
  static const Color primaryBlue = Color(0xFF2563EB);  // WCAG AA crisp blue
  static const Color lightBlue = Color(0xFF60A5FA);    // Dark-mode accent blue
  static const Color paleSky = Color(0xFF93C5FD);      // Soft tint accent
  static const Color offWhite = Color(0xFFF4F5F7);     // Calm light canvas

  // Tonal Surface Hierarchy (Surface separation replaces borders)
  static const Color surfaceLight = Color(0xFFFFFFFF); // Elevated card (Light)
  static const Color surfaceDark = Color(0xFF1E2430);  // Elevated card (Dark)
  static const Color subtleLight = Color(0xFFF3F4F6);  // Nested tonal fill (Light)
  static const Color subtleDark = Color(0xFF262E3D);   // Nested tonal fill (Dark)
  static const Color borderLight = Color(0xFFE5E7EB);  // Hairline / focus only
  static const Color borderDark = Color(0xFF333C4D);   // Hairline / focus only
  static const Color mutedTextLight = Color(0xFF6B7280); // Gray 500 (AA on white)
  static const Color mutedTextDark = Color(0xFF9CA3AF);  // Gray 400 (AA on dark)

  // Status & Priority Colors (PRD 5.4 & 10.4)
  static const Color expired = Color(0xFFEF4444);      // Red
  static const Color expiringSoon = Color(0xFFF59E0B);  // Amber
  static const Color safe = Color(0xFF10B981);          // Emerald Green
  static const Color info = Color(0xFF2563EB);          // Info Blue

  // Category Accent Colors
  static const Color foodAndBeverage = Color(0xFFF97316);
  static const Color skincareAndBeauty = Color(0xFFEC4899);
  static const Color household = Color(0xFF8B5CF6);
  static const Color personalCare = Color(0xFF14B8A6);
  static const Color other = Color(0xFF64748B);
}
