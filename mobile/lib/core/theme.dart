import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Official GuardX Brand Design Tokens
/// - Primary: Midnight Indigo (#34306B)
/// - Secondary: Deep Teal (#087F8C)
/// - Accent: Soft Lavender (#A99BFF)
/// - Emergency: Coral Red (#FF4D5A)
/// - Light Background: Soft Mist (#F2F4FA)
/// - Dark Background: Deep Navy (#10152B)
class GuardXColors {
  GuardXColors._();

  // Official GuardX Brand Palette
  static const Color midnightIndigo = Color(0xFF34306B);
  static const Color deepTeal = Color(0xFF087F8C);
  static const Color softLavender = Color(0xFFA99BFF);
  static const Color coralRed = Color(0xFFFF4D5A);
  static const Color softMist = Color(0xFFF2F4FA);
  static const Color deepNavy = Color(0xFF10152B);

  // Compatibility semantic aliases mapped to the new GuardX identity
  static const Color electricCyan = softLavender;
  static const Color electricBlue = midnightIndigo;
  static const Color midnightNavy = deepNavy;
  static const Color deepSpace = Color(0xFF0B0E20);
  static const Color tealAccent = deepTeal;
  static const Color violetAccent = softLavender;

  // Dark Surfaces (Deep Navy system)
  static const Color darkBackground = Color(0xFF10152B);
  static const Color darkSurfaceLowest = Color(0xFF0B0F20);
  static const Color darkSurfaceLow = Color(0xFF171D38);
  static const Color darkSurface = Color(0xFF1E2546);
  static const Color darkSurfaceHigh = Color(0xFF272F57);
  static const Color darkOutline = Color(0xFF343D6E);
  static const Color darkOutlineSubtle = Color(0x33A99BFF);

  // Dark Text
  static const Color darkTextPrimary = Color(0xFFF5F6FC);
  static const Color darkTextSecondary = Color(0xFFB5BCDA);
  static const Color darkTextMuted = Color(0xFF7D85AD);

  // Light Surfaces (Soft Mist system)
  static const Color lightBackground = Color(0xFFF2F4FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceLow = Color(0xFFE7EAF6);
  static const Color lightOutline = Color(0xFFD0D5EA);
  static const Color lightPrimary = Color(0xFF34306B);
  static const Color lightTextPrimary = Color(0xFF181B34);
  static const Color lightTextSecondary = Color(0xFF51577A);

  // Semantic Status Colors
  static const Color safe = Color(0xFF0D9488);
  static const Color safeContainer = Color(0xFF0B4F4A);
  static const Color caution = Color(0xFFF59E0B);
  static const Color cautionContainer = Color(0xFF4B2B08);
  static const Color emergency = Color(0xFFFF4D5A);
  static const Color emergencyDeep = Color(0xFFE0313F);
  static const Color emergencyContainer = Color(0xFF6B1822);

  // Brand Gradients
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF34306B), Color(0xFF1D2447), Color(0xFF103A46)],
  );

  static const LinearGradient cyanActionGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF34306B), Color(0xFF087F8C)],
  );

  static const LinearGradient aiGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF34306B), Color(0xFF232852)],
  );

  static const LinearGradient sosGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFF5E6A), Color(0xFFE0313F)],
  );

  static Color scoreColor(int score) {
    if (score >= 80) return safe;
    if (score >= 60) return caution;
    return emergency;
  }

  static Color riskLevelColor(String level) {
    final l = level.toLowerCase();
    if (l.contains('low')) return safe;
    if (l.contains('moderate')) return caution;
    if (l.contains('elevated') || l.contains('high')) return emergency;
    return softLavender;
  }
}

class GuardXSpacing {
  GuardXSpacing._();
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double section = 28;
}

class GuardXRadius {
  GuardXRadius._();
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 26;
  static const double pill = 999;
}

class GuardXMotion {
  GuardXMotion._();
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration normal = Duration(milliseconds: 260);
  static const Duration slow = Duration(milliseconds: 480);
  static const Duration scoreRing = Duration(milliseconds: 850);
}

class GuardXShadows {
  GuardXShadows._();
  static List<BoxShadow> softCard(bool isDark) => [
        BoxShadow(
          color: isDark ? Colors.black.withValues(alpha: 0.30) : const Color(0x1434306B),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ];

  static List<BoxShadow> cyanGlow = [
    BoxShadow(
      color: GuardXColors.softLavender.withValues(alpha: 0.25),
      blurRadius: 22,
      spreadRadius: 1,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> emergencyGlow = [
    BoxShadow(
      color: GuardXColors.coralRed.withValues(alpha: 0.42),
      blurRadius: 28,
      spreadRadius: 2,
      offset: const Offset(0, 6),
    ),
  ];
}

class GuardXTheme {
  GuardXTheme._();

  static ThemeData get darkTheme {
    final baseText = GoogleFonts.rubikTextTheme(ThemeData.dark().textTheme);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: GuardXColors.deepNavy,
      canvasColor: GuardXColors.deepNavy,
      colorScheme: const ColorScheme.dark(
        primary: GuardXColors.softLavender,
        onPrimary: GuardXColors.deepNavy,
        secondary: GuardXColors.deepTeal,
        onSecondary: Colors.white,
        tertiary: GuardXColors.midnightIndigo,
        onTertiary: Colors.white,
        error: GuardXColors.coralRed,
        onError: Colors.white,
        surface: GuardXColors.darkSurfaceLow,
        onSurface: GuardXColors.darkTextPrimary,
        outline: GuardXColors.darkOutline,
      ),
      textTheme: baseText.copyWith(
        displaySmall: GoogleFonts.plusJakartaSans(
          fontSize: 30,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
          color: GuardXColors.darkTextPrimary,
        ),
        headlineMedium: GoogleFonts.plusJakartaSans(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: GuardXColors.darkTextPrimary,
        ),
        headlineSmall: GoogleFonts.plusJakartaSans(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          color: GuardXColors.darkTextPrimary,
        ),
        titleLarge: GoogleFonts.plusJakartaSans(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: GuardXColors.darkTextPrimary,
        ),
        titleMedium: GoogleFonts.plusJakartaSans(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: GuardXColors.darkTextPrimary,
        ),
        bodyLarge: GoogleFonts.rubik(fontSize: 15, color: GuardXColors.darkTextPrimary),
        bodyMedium: GoogleFonts.rubik(fontSize: 13.5, color: GuardXColors.darkTextSecondary),
        bodySmall: GoogleFonts.rubik(fontSize: 12, color: GuardXColors.darkTextMuted),
        labelLarge: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: GuardXColors.deepNavy,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: GuardXColors.darkTextPrimary,
        ),
        iconTheme: const IconThemeData(color: GuardXColors.darkTextPrimary),
      ),
      cardTheme: CardThemeData(
        color: GuardXColors.darkSurfaceLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GuardXRadius.lg),
          side: const BorderSide(color: GuardXColors.darkOutline),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: GuardXColors.darkSurface,
        hintStyle: const TextStyle(color: GuardXColors.darkTextMuted, fontSize: 13.5),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(GuardXRadius.md),
          borderSide: const BorderSide(color: GuardXColors.darkOutline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(GuardXRadius.md),
          borderSide: const BorderSide(color: GuardXColors.darkOutline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(GuardXRadius.md),
          borderSide: const BorderSide(color: GuardXColors.softLavender, width: 1.4),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: GuardXColors.darkSurfaceLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: GuardXColors.darkSurfaceHigh,
        contentTextStyle: GoogleFonts.rubik(color: GuardXColors.darkTextPrimary, fontSize: 13),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dividerColor: GuardXColors.darkOutline,
    );
  }

  static ThemeData get lightTheme {
    final baseText = GoogleFonts.rubikTextTheme(ThemeData.light().textTheme);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: GuardXColors.softMist,
      canvasColor: GuardXColors.softMist,
      colorScheme: const ColorScheme.light(
        primary: GuardXColors.midnightIndigo,
        onPrimary: Colors.white,
        secondary: GuardXColors.deepTeal,
        onSecondary: Colors.white,
        tertiary: GuardXColors.softLavender,
        onTertiary: GuardXColors.midnightIndigo,
        error: GuardXColors.coralRed,
        onError: Colors.white,
        surface: GuardXColors.lightSurface,
        onSurface: GuardXColors.lightTextPrimary,
        outline: GuardXColors.lightOutline,
      ),
      textTheme: baseText.copyWith(
        headlineMedium: GoogleFonts.plusJakartaSans(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: GuardXColors.lightTextPrimary,
        ),
        headlineSmall: GoogleFonts.plusJakartaSans(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: GuardXColors.lightTextPrimary,
        ),
        titleLarge: GoogleFonts.plusJakartaSans(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: GuardXColors.lightTextPrimary,
        ),
        titleMedium: GoogleFonts.plusJakartaSans(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: GuardXColors.lightTextPrimary,
        ),
        bodyMedium: GoogleFonts.rubik(fontSize: 13.5, color: GuardXColors.lightTextSecondary),
        bodySmall: GoogleFonts.rubik(fontSize: 12, color: GuardXColors.lightTextSecondary),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: GuardXColors.softMist,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: GuardXColors.lightTextPrimary,
        ),
        iconTheme: const IconThemeData(color: GuardXColors.lightTextPrimary),
      ),
      cardTheme: CardThemeData(
        color: GuardXColors.lightSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(GuardXRadius.lg),
          side: const BorderSide(color: GuardXColors.lightOutline),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(GuardXRadius.md),
          borderSide: const BorderSide(color: GuardXColors.lightOutline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(GuardXRadius.md),
          borderSide: const BorderSide(color: GuardXColors.midnightIndigo, width: 1.4),
        ),
      ),
      dividerColor: GuardXColors.lightOutline,
    );
  }
}
