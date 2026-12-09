import 'package:flutter/material.dart';

abstract final class AppPalette {
  static const background = Color(0xFFF8FAFC);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFE2E8F0);
  static const primary = Color(0xFF3B5BDB);
  static const primaryHover = Color(0xFF364FC7);
  static const ai = Color(0xFF7048E8);
  static const aiBackground = Color(0xFFF3F0FF);
  static const text = Color(0xFF1E293B);
  static const secondaryText = Color(0xFF64748B);
  static const muted = Color(0xFF94A3B8);
  static const mastered = Color(0xFF059669);
  static const masteredBackground = Color(0xFFECFDF5);
  static const inProgress = Color(0xFF0284C7);
  static const inProgressBackground = Color(0xFFF0F9FF);
  static const review = Color(0xFFB45309);
  static const reviewBackground = Color.fromARGB(255, 255, 239, 235);
  static const critical = Color(0xFFE11D48);
  static const criticalBackground = Color(0xFFFFF1F2);

  // Darker text variants meet AA for small text on the specified pale badges.
  static const masteredText = Color(0xFF047857);
  static const inProgressText = Color(0xFF0369A1);

  static const subjects = [
    Color(0xFF3B82F6),
    Color(0xFF8B5CF6),
    Color(0xFFF59E0B),
    Color(0xFF06B6D4),
    Color(0xFF10B981),
  ];

  static ThemeData theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final bg = dark ? const Color(0xFF0F172A) : background;
    final card = dark ? const Color(0xFF1E293B) : surface;
    final line = dark ? const Color(0xFF334155) : border;
    final action = dark ? const Color(0xFF60A5FA) : primary;
    final foreground = dark ? const Color(0xFFF1F5F9) : text;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: brightness,
        ).copyWith(
          primary: action,
          onPrimary: dark ? bg : surface,
          primaryContainer: dark
              ? const Color(0xFF1E3A5F)
              : const Color(0xFFEDF2FF),
          onPrimaryContainer: action,
          secondary: action,
          onSecondary: dark ? bg : surface,
          secondaryContainer: dark
              ? const Color(0xFF1E3A5F)
              : const Color(0xFFEDF2FF),
          onSecondaryContainer: action,
          tertiary: dark ? const Color(0xFFA78BFA) : ai,
          tertiaryContainer: dark ? const Color(0xFF2D2548) : aiBackground,
          onTertiaryContainer: dark ? const Color(0xFFA78BFA) : ai,
          surface: card,
          onSurface: foreground,
          onSurfaceVariant: dark ? muted : secondaryText,
          surfaceContainerLowest: bg,
          surfaceContainerLow: bg,
          surfaceContainer: card,
          surfaceContainerHigh: line,
          surfaceContainerHighest: line,
          outline: dark ? muted : secondaryText,
          outlineVariant: line,
          error: dark ? const Color(0xFFFB7185) : critical,
          onError: dark ? bg : surface,
          errorContainer: dark ? const Color(0xFF4C1D2B) : criticalBackground,
          onErrorContainer: dark ? const Color(0xFFFDA4AF) : critical,
          surfaceTint: Colors.transparent,
        );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      disabledColor: muted,
      dividerColor: line,
      tooltipTheme: const TooltipThemeData(
        waitDuration: Duration(milliseconds: 400),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        iconColor: scheme.onSurfaceVariant,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      navigationRailTheme: NavigationRailThemeData(
        indicatorColor: scheme.primaryContainer,
        selectedIconTheme: IconThemeData(color: action),
        unselectedIconTheme: IconThemeData(color: scheme.onSurfaceVariant),
        selectedLabelTextStyle: TextStyle(
          color: action,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: TextStyle(color: scheme.onSurfaceVariant),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: foreground,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: foreground,
          fontSize: 22,
          fontWeight: FontWeight.w800,
        ),
      ),
      cardTheme: CardThemeData(
        color: card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: line),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: action, width: 1.6),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: card,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            color: states.contains(WidgetState.selected)
                ? action
                : scheme.onSurfaceVariant,
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: action,
        foregroundColor: scheme.onPrimary,
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style:
            FilledButton.styleFrom(
              minimumSize: const Size(48, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ).copyWith(
              backgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.disabled)) return null;
                if (states.contains(WidgetState.hovered)) {
                  return dark ? const Color(0xFF93C5FD) : primaryHover;
                }
                return action;
              }),
            ),
      ),
    );
  }
}
