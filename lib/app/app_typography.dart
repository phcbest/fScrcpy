import 'dart:io';

import 'package:flutter/material.dart';

/// Unified desktop typography system providing aligned CJK/Latin font stacks
/// and a consistent type scale across Windows, macOS, and Linux.
class AppTypography {
  const AppTypography._();

  static String get uiFontFamily {
    if (Platform.isWindows) return 'Microsoft YaHei UI';
    if (Platform.isMacOS) return 'PingFang SC';
    return 'Noto Sans CJK SC';
  }

  static List<String> get uiFontFamilyFallback {
    if (Platform.isWindows) {
      return const [
        'Segoe UI Variable',
        'Segoe UI',
        'Microsoft YaHei',
        'sans-serif',
      ];
    }
    if (Platform.isMacOS) {
      return const ['.AppleSystemUIFont', 'Hiragino Sans GB', 'Helvetica Neue'];
    }
    return const ['WenQuanYi Micro Hei', 'Ubuntu', 'sans-serif'];
  }

  static String get monoFontFamily {
    if (Platform.isWindows) return 'Cascadia Mono';
    if (Platform.isMacOS) return 'SF Mono';
    return 'JetBrains Mono';
  }

  static List<String> get monoFontFamilyFallback {
    if (Platform.isWindows) {
      return const ['Consolas', 'Microsoft YaHei UI', 'monospace'];
    }
    if (Platform.isMacOS) {
      return const ['Menlo', 'PingFang SC', 'monospace'];
    }
    return const ['DejaVu Sans Mono', 'Noto Sans CJK SC', 'monospace'];
  }

  /// Monospace style with CJK fallback so mixed paths/logs keep uniform height.
  static TextStyle mono(
    BuildContext context, {
    double fontSize = 12,
    Color? color,
    FontWeight? fontWeight,
    double height = 1.4,
  }) {
    final defaultColor = Theme.of(context).colorScheme.onSurface;
    return TextStyle(
      fontFamily: monoFontFamily,
      fontFamilyFallback: monoFontFamilyFallback,
      fontSize: fontSize,
      height: height,
      fontWeight: fontWeight,
      color: color ?? defaultColor,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static ThemeData buildTheme(
    Brightness brightness, {
    Color seedColor = const Color(0xFF2563EB),
  }) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
    );

    TextStyle style(
      double size, {
      FontWeight weight = FontWeight.w400,
      double height = 1.4,
      Color? color,
    }) {
      return TextStyle(
        fontFamily: uiFontFamily,
        fontFamilyFallback: uiFontFamilyFallback,
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: 0,
        color: color ?? colorScheme.onSurface,
      );
    }

    final textTheme = TextTheme(
      headlineSmall: style(20, weight: FontWeight.w700, height: 1.3),
      titleLarge: style(18, weight: FontWeight.w700, height: 1.3),
      titleMedium: style(15, weight: FontWeight.w600, height: 1.35),
      titleSmall: style(13.5, weight: FontWeight.w600, height: 1.35),
      bodyLarge: style(14, height: 1.45),
      bodyMedium: style(13, height: 1.45),
      bodySmall: style(12, height: 1.4, color: colorScheme.onSurfaceVariant),
      labelLarge: style(13, weight: FontWeight.w500, height: 1.3),
      labelMedium: style(12, weight: FontWeight.w500, height: 1.3),
      labelSmall: style(11, weight: FontWeight.w500, height: 1.25),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      visualDensity: VisualDensity.compact,
      scaffoldBackgroundColor: colorScheme.surface,
      fontFamily: uiFontFamily,
      fontFamilyFallback: uiFontFamilyFallback,
      textTheme: textTheme,
      tabBarTheme: TabBarThemeData(
        labelStyle: style(13, weight: FontWeight.w600, height: 1.2),
        unselectedLabelStyle: style(13, weight: FontWeight.w500, height: 1.2),
      ),
      chipTheme: ChipThemeData(
        labelStyle: style(12, weight: FontWeight.w500, height: 1.2),
      ),
      inputDecorationTheme: InputDecorationTheme(
        labelStyle: style(13, color: colorScheme.onSurfaceVariant),
        hintStyle: style(12.5, color: colorScheme.onSurfaceVariant),
      ),
    );
  }
}
