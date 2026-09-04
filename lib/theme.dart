import 'package:flutter/material.dart';

class AppColors {
  static const bg      = Color(0xFF080D1A);
  static const surface = Color(0xFF111827);
  static const card    = Color(0xFF1A2640);
  static const border  = Color(0xFF253350);
  static const divider = Color(0xFF1E2D45);

  static const primary      = Color(0xFF3B82F6);
  static const primaryLight = Color(0xFF60A5FA);
  static const primaryGlow  = Color(0xFF1D4ED8);
  static const primaryDeep  = Color(0xFF1E3A6E);

  static const text      = Color(0xFFF1F5F9);
  static const textMuted = Color(0xFF8B9FC7);
  // Lightened from the original #3D5880 (contrast ratio ~2:1, fails WCAG AA)
  // to meet the 4.5:1 minimum for normal text against all surface colors.
  static const textDim   = Color(0xFF7592BD);

  static const darkMapStyle =
    '[{"elementType":"geometry","stylers":[{"color":"#080d1a"}]},'
    '{"elementType":"labels.text.fill","stylers":[{"color":"#8b9fc7"}]},'
    '{"elementType":"labels.text.stroke","stylers":[{"color":"#080d1a"}]},'
    '{"elementType":"labels.icon","stylers":[{"visibility":"simplified"}]},'
    '{"featureType":"administrative","elementType":"geometry","stylers":[{"color":"#1a2640"}]},'
    '{"featureType":"road","elementType":"geometry","stylers":[{"color":"#1a2640"}]},'
    '{"featureType":"road.arterial","elementType":"geometry","stylers":[{"color":"#1e2d45"}]},'
    '{"featureType":"road.highway","elementType":"geometry","stylers":[{"color":"#253350"}]},'
    '{"featureType":"road.highway","elementType":"labels.text.fill","stylers":[{"color":"#c5d3e8"}]},'
    '{"featureType":"road.local","elementType":"labels.text.fill","stylers":[{"color":"#3d5880"}]},'
    '{"featureType":"transit","elementType":"geometry","stylers":[{"color":"#1a2640"}]},'
    '{"featureType":"transit.station","elementType":"labels.text.fill","stylers":[{"color":"#3d5880"}]},'
    '{"featureType":"water","elementType":"geometry","stylers":[{"color":"#020810"}]},'
    '{"featureType":"water","elementType":"labels.text.fill","stylers":[{"color":"#253350"}]},'
    '{"featureType":"poi","elementType":"geometry","stylers":[{"color":"#0d1828"}]},'
    '{"featureType":"poi","elementType":"labels.text.fill","stylers":[{"color":"#3d5880"}]},'
    '{"featureType":"poi.park","elementType":"geometry.fill","stylers":[{"color":"#091410"}]},'
    '{"featureType":"landscape.natural","elementType":"geometry","stylers":[{"color":"#0a1220"}]},'
    '{"featureType":"landscape.man_made","elementType":"geometry","stylers":[{"color":"#0e1828"}]}]';
}

ThemeData buildDarkTheme() => ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.bg,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        surface: AppColors.surface,
        onSurface: AppColors.text,
      ),
      inputDecorationTheme: const InputDecorationTheme(border: InputBorder.none),
      textTheme: const TextTheme(
        bodyMedium: TextStyle(color: AppColors.text),
      ),
    );
