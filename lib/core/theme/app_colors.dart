import 'package:flutter/material.dart';

class AppColors {
  // iOS 27 Inspired Clean System Palette
  static const Color darkCharcoal = Color(0xFF000000); // True iOS dark grouped canvas
  static const Color inkLight = Color(0xFF1C1C1E);     // Primary text on light canvas
  static const Color primaryBlue = Color(0xFF007AFF);  // Apple iOS System Blue (Light)
  static const Color lightBlue = Color(0xFF0A84FF);    // Apple iOS System Blue (Dark)
  static const Color paleSky = Color(0xFF64D2FF);      // Soft highlight accent
  static const Color offWhite = Color(0xFFF2F2F7);     // Apple System Grouped Background (Light)

  // Concentric Surface Hierarchy (Inset-Grouped Canvas + Crisp Pure Cards)
  static const Color surfaceLight = Color(0xFFFFFFFF); // Pure white card surface (Light)
  static const Color surfaceDark = Color(0xFF1C1C1E);  // Elevated dark card surface (Dark)
  static const Color subtleLight = Color(0xFFF2F2F7);  // Nested soft pill / track (Light)
  static const Color subtleDark = Color(0xFF2C2C2E);   // Nested elevated control (Dark)
  static const Color borderLight = Color(0xFFE5E5EA);  // Apple hairline separator (Light)
  static const Color borderDark = Color(0xFF38383A);   // Apple hairline separator (Dark)
  static const Color mutedTextLight = Color(0xFF6C6C70); // Secondary label (WCAG AA)
  static const Color mutedTextDark = Color(0xFF98989F);  // Secondary label dark (WCAG AA)

  // Semantic Status Colors (Apple iOS HIG)
  static const Color expired = Color(0xFFFF3B30);      // System Red
  static const Color expiringSoon = Color(0xFFFF9500); // System Orange
  static const Color safe = Color(0xFF34C759);         // System Green
  static const Color info = Color(0xFF007AFF);         // System Blue

  // Category Accent Colors
  static const Color foodAndBeverage = Color(0xFFFF9500);
  static const Color skincareAndBeauty = Color(0xFFFF2D55);
  static const Color household = Color(0xFFAF52DE);
  static const Color personalCare = Color(0xFF30B0C7);
  static const Color other = Color(0xFF8E8E93);
}
