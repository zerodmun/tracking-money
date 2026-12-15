import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/app_constants.dart';
import '../errors/app_exception.dart';

class DynamicColorService {
  static const _channel = MethodChannel('com.trackingmoney.app/theme');

  static Future<Color?> getAndroidDynamicSeedColor() async {
    try {
      final int? colorValue =
          await _channel.invokeMethod<int>('getDynamicAccentColor');
      if (colorValue == null) return null;
      return Color(colorValue);
    } catch (_) {
      return null;
    }
  }
}

class AppTheme {
  AppTheme._();

  // Light Mode Palette: Airy Cool-White + Vibrant Indigo (#5B5CE6) + Royal Indigo Hero
  static const Color primaryIndigo = Color(0xFF5B5CE6);
  static const Color navyDark = Color(0xFF141B34);
  static const Color lightHeroStart = Color(0xFF4F46E5);
  static const Color lightHeroEnd = Color(0xFF6366F1);
  static const Color lightSettingsCardBg = Color(0xFFF6F7FF);
  static const Color lightSettingsCardBorder = Color(0xFFE1E5FA);

  // Dark Mode Palette (Distinct): Deep Obsidian (#0D1117) + Luminous Teal (#2DD4BF) + Slate (#1B2432)
  static const Color darkAccentTeal = Color(0xFF2DD4BF);
  static const Color darkHeroSlate = Color(0xFF1B2432);

  static Color brandAccent(Brightness brightness) =>
      brightness == Brightness.dark ? darkAccentTeal : primaryIndigo;

  static Color brandHero(Brightness brightness) =>
      brightness == Brightness.dark ? darkHeroSlate : lightHeroStart;

  static BoxDecoration brandHeroDecoration(
    Brightness brightness, {
    double borderRadius = 22,
  }) {
    if (brightness == Brightness.dark) {
      return BoxDecoration(
        color: darkHeroSlate,
        borderRadius: BorderRadius.circular(borderRadius),
      );
    }
    return BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [lightHeroStart, lightHeroEnd],
      ),
      borderRadius: BorderRadius.circular(borderRadius),
      boxShadow: [
        BoxShadow(
          color: lightHeroStart.withValues(alpha: 0.24),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }

  static ThemeData buildLight({Color? dynamicSeed}) {
    final seed = dynamicSeed ?? primaryIndigo;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
      primary: primaryIndigo,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFEEF0FF),
      onPrimaryContainer: const Color(0xFF282A82),
      secondary: navyDark,
      surface: const Color(0xFFF5F6FA),
      onSurface: const Color(0xFF141B34),
      onSurfaceVariant: const Color(0xFF6B7280),
    );
    return _buildTheme(colorScheme, AppColorsExtension.light);
  }

  static ThemeData buildDark({Color? dynamicSeed}) {
    final seed = dynamicSeed ?? darkAccentTeal;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
      primary: darkAccentTeal,
      onPrimary: const Color(0xFF06201D),
      primaryContainer: const Color(0xFF123632),
      onPrimaryContainer: const Color(0xFFCCFBF1),
      secondary: const Color(0xFF94A3B8),
      surface: const Color(0xFF0D1117),
      onSurface: const Color(0xFFF1F5F9),
      onSurfaceVariant: const Color(0xFF94A3B8),
    );
    return _buildTheme(colorScheme, AppColorsExtension.dark);
  }

  static ThemeData _buildTheme(
    ColorScheme colorScheme,
    AppColorsExtension semanticColors,
  ) {
    final isDark = colorScheme.brightness == Brightness.dark;
    final baseTextTheme = ThemeData(
      brightness: colorScheme.brightness,
      fontFamily: AppConstants.fontFamily,
    ).textTheme;

    final scaffoldBg =
        isDark ? const Color(0xFF0D1117) : const Color(0xFFF5F6FA);
    final cardBg =
        isDark ? const Color(0xFF161B22) : const Color(0xFFFFFFFF);
    final borderCol =
        isDark ? const Color(0xFF26303D) : const Color(0xFFECEEF5);
    final inputBg =
        isDark ? const Color(0xFF1C232D) : const Color(0xFFFFFFFF);
    final accent = brandAccent(colorScheme.brightness);
    final onAccent = isDark ? const Color(0xFF06201D) : Colors.white;

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: AppConstants.fontFamily,
      textTheme: baseTextTheme.copyWith(
        headlineMedium: baseTextTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        headlineSmall: baseTextTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        titleLarge: baseTextTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        titleMedium: baseTextTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
        ),
        labelLarge: baseTextTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      scaffoldBackgroundColor: scaffoldBg,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        backgroundColor: scaffoldBg,
        foregroundColor: colorScheme.onSurface,
        titleTextStyle: TextStyle(
          fontFamily: AppConstants.fontFamily,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: cardBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderCol, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputBg,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: borderCol),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: borderCol),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: accent, width: 1.6),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: onAccent,
        elevation: 4,
        shape: const CircleBorder(),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: accent,
          selectedForegroundColor: onAccent,
          side: BorderSide(color: borderCol),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cardBg,
        selectedColor: accent,
        secondarySelectedColor: accent,
        labelStyle: TextStyle(
          fontFamily: AppConstants.fontFamily,
          fontWeight: FontWeight.w500,
          color: colorScheme.onSurface,
        ),
        secondaryLabelStyle: TextStyle(
          fontFamily: AppConstants.fontFamily,
          fontWeight: FontWeight.w600,
          color: onAccent,
        ),
        checkmarkColor: onAccent,
        side: BorderSide(color: borderCol),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      dividerTheme: DividerThemeData(color: borderCol, thickness: 1),
      extensions: [semanticColors],
    );
  }
}

extension ThemeColorsGetter on BuildContext {
  AppColorsExtension get appColors =>
      Theme.of(this).extension<AppColorsExtension>() ?? AppColorsExtension.light;
}
