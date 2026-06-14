import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../shared/providers/accessibility_provider.dart';

/// AR Museum design system
/// Supports: light, dark, high-contrast, and three colorblind modes
class AppTheme {
  AppTheme._();

  // ── Brand Palette ────────────────────────────────────────────
  static const _primaryBlue     = Color(0xFF534AB7); // museum indigo
  static const _primaryLight    = Color(0xFF7F77DD);
  static const _accentAmber     = Color(0xFFE8A020); // artifact gold
  static const _surfaceDark     = Color(0xFF1A1A2E);
  static const _surfaceCard     = Color(0xFF16213E);

  // ── Colorblind-Safe Alternatives ────────────────────────────
  // Deuteranopia (red-green): replace green with blue
  static const _deutPrimary = Color(0xFF0066CC);
  static const _deutAccent  = Color(0xFFF5A623);

  // Protanopia (red-blind): safer orange-blue scheme
  static const _protPrimary = Color(0xFF0077BB);
  static const _protAccent  = Color(0xFFEE7733);

  // Tritanopia (blue-yellow): purple-red safe palette
  static const _tritPrimary = Color(0xFF9B2335);
  static const _tritAccent  = Color(0xFF009988);

  // ── Typography ───────────────────────────────────────────────
  static TextTheme _buildTextTheme(Color textColor) {
    return GoogleFonts.interTextTheme().copyWith(
      displayLarge:  GoogleFonts.inter(fontSize: 32, fontWeight: FontWeight.w300, color: textColor),
      displayMedium: GoogleFonts.inter(fontSize: 28, fontWeight: FontWeight.w400, color: textColor),
      headlineLarge: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w600, color: textColor),
      headlineMedium:GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w500, color: textColor),
      titleLarge:    GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: textColor),
      titleMedium:   GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: textColor),
      bodyLarge:     GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w400, color: textColor),
      bodyMedium:    GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w400, color: textColor),
      bodySmall:     GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w400, color: textColor.withOpacity(0.7)),
      labelLarge:    GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600, color: textColor),
    );
  }

  // ── Color scheme selection by accessibility mode ────────────
  static ColorScheme _colorScheme({
    required bool isDark,
    required AccessibilityMode mode,
  }) {
    Color primary, secondary;

    switch (mode) {
      case AccessibilityMode.deuteranopia:
        primary = _deutPrimary; secondary = _deutAccent;
        break;
      case AccessibilityMode.protanopia:
        primary = _protPrimary; secondary = _protAccent;
        break;
      case AccessibilityMode.tritanopia:
        primary = _tritPrimary; secondary = _tritAccent;
        break;
      default:
        primary = _primaryBlue; secondary = _accentAmber;
    }

    if (isDark) {
      return ColorScheme.dark(
        primary:      primary,
        secondary:    secondary,
        surface:      _surfaceDark,
        onPrimary:    Colors.white,
        onSecondary:  Colors.black,
        onSurface:    Colors.white.withOpacity(0.87),
        error:        const Color(0xFFCF6679),
      );
    }

    return ColorScheme.light(
      primary:      primary,
      secondary:    secondary,
      surface:      const Color(0xFFF8F7FF),
      onPrimary:    Colors.white,
      onSecondary:  Colors.white,
      onSurface:    const Color(0xFF1A1A2E),
      error:        const Color(0xFFB00020),
    );
  }

  // ── Light Theme ──────────────────────────────────────────────
  static ThemeData light(AccessibilitySettings accessibility) {
    final scheme = _colorScheme(isDark: false, mode: accessibility.colorblindMode);
    return _buildTheme(scheme, isDark: false, accessibility: accessibility);
  }

  // ── Dark Theme ───────────────────────────────────────────────
  static ThemeData dark(AccessibilitySettings accessibility) {
    final scheme = _colorScheme(isDark: true, mode: accessibility.colorblindMode);
    return _buildTheme(scheme, isDark: true, accessibility: accessibility);
  }

  static ThemeData _buildTheme(
    ColorScheme scheme, {
    required bool isDark,
    required AccessibilitySettings accessibility,
  }) {
    final textColor = isDark ? Colors.white.withOpacity(0.87) : const Color(0xFF1A1A2E);

    return ThemeData(
      useMaterial3:  true,
      colorScheme:   scheme,
      textTheme:     _buildTextTheme(textColor),

      // AppBar
      appBarTheme: AppBarTheme(
        backgroundColor:  isDark ? _surfaceDark : Colors.white,
        foregroundColor:  textColor,
        elevation:        0,
        scrolledUnderElevation: 1,
        centerTitle:      true,
        titleTextStyle: GoogleFonts.inter(
          fontSize:   17,
          fontWeight: FontWeight.w600,
          color:      textColor,
        ),
      ),

      // Cards
      cardTheme: CardThemeData(
        color:        isDark ? _surfaceCard : Colors.white,
        elevation:    isDark ? 0 : 2,
        shadowColor:  Colors.black12,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: isDark
            ? BorderSide(color: Colors.white.withOpacity(0.08))
            : BorderSide.none,
        ),
      ),

      // Elevated Button
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          elevation:       0,
          padding:         const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          minimumSize:     Size(accessibility.largeTargets ? 120 : 88, accessibility.largeTargets ? 56 : 48),
          shape:           RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle:       GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),

      // Text Button
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          padding:         const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          minimumSize:     Size(0, accessibility.largeTargets ? 52 : 44),
          shape:           RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),

      // Input fields
      inputDecorationTheme: InputDecorationTheme(
        filled:      true,
        fillColor:   isDark ? Colors.white.withOpacity(0.06) : Colors.black.withOpacity(0.04),
        border:      OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:   BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:   BorderSide(color: scheme.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle:     TextStyle(color: textColor.withOpacity(0.4)),
      ),

      // Bottom Sheet
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor:     isDark ? _surfaceCard : Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        showDragHandle: true,
        dragHandleColor: textColor.withOpacity(0.3),
      ),

      // Navigation Bar (bottom)
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor:     isDark ? _surfaceDark : Colors.white,
        indicatorColor:      scheme.primary.withOpacity(0.12),
        labelTextStyle: WidgetStateProperty.all(
          GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w500),
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: scheme.primary, size: 24);
          }
          return IconThemeData(color: textColor.withOpacity(0.5), size: 24);
        }),
      ),

      // Chip
      chipTheme: ChipThemeData(
        backgroundColor:  isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.06),
        labelStyle:       TextStyle(fontSize: 12, color: textColor),
        padding:          const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        shape:            RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),

      // Divider
      dividerTheme: DividerThemeData(
        color:   textColor.withOpacity(0.08),
        thickness: 0.5,
      ),

      // Scaffold background
      scaffoldBackgroundColor: isDark ? const Color(0xFF111827) : const Color(0xFFF5F5F8),
    );
  }
}

/// App-level color constants (used in AR overlay UI)
class AppColors {
  static const primary      = Color(0xFF534AB7);
  static const primaryLight = Color(0xFF7F77DD);
  static const accent       = Color(0xFFE8A020);
  static const success      = Color(0xFF16A34A);
  static const error        = Color(0xFFDC2626);
  static const arOverlay    = Color(0x99000000); // AR HUD background
  static const arHighlight  = Color(0xFF7F77DD); // AR scan ring / anchors
}
