import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class HeritageTheme {
  // Brand Colors from Design System
  static const Color primary = Color(0xFF10465B);
  static const Color primaryDark = Color(0xFF042835);
  static const Color primaryLight = Color(0xFF598AA6);

  static const Color secondary = Color(0xFFA67559);
  static const Color secondaryMedium = Color(0xFFC09680);
  static const Color secondaryLight = Color(0xFFD3AA94);

  static const Color tertiary = Color(0xFFFFD485);
  static const Color tertiaryMedium = Color(0xFFFFEAC2);
  static const Color tertiaryLight = Color(0xFFFFF5E9);

  // Neutral Colors (corrected)
  static const Color neutral1 = Color(0xFF212121);
  static const Color neutral2 = Color(0xFF616161);
  static const Color alternate = Color(0xFFE6E6E6);
  static const Color accent4 = Color(0xFFF7F7F7);

  // Feedback Colors (corrected)
  static const Color error = Color(0xFFA6595A);
  static const Color error10 = Color(0xFFF6EEEF);
  static const Color success = Color(0xFF8AA659);
  static const Color success10 = Color(0xFFF3F6EE);

  // Legacy color compatibility (for existing code)
  static const Color accent = tertiary;
  static const Color background = Colors.white;
  static const Color divider = alternate;
  static const Color textDark = neutral1;
  static const Color textMedium = neutral2;
  static const Color textLight = neutral2;
  static const Color info = primaryLight;
  static const Color warning = tertiary;

  // Typography Styles
  static final TextStyle headingLarge = GoogleFonts.rubik(
    fontSize: 28,
    fontWeight: FontWeight.bold,
    letterSpacing: -0.02,
    color: secondary, // Brown headings on light backgrounds
    height: 1.29,
  );

  static final TextStyle headingMedium = GoogleFonts.rubik(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    letterSpacing: -0.02,
    color: secondary, // Brown headings
    height: 1.17,
  );

  static final TextStyle headingSmall = GoogleFonts.rubik(
    fontSize: 20,
    fontWeight: FontWeight.bold,
    letterSpacing: -0.02,
    color: secondary, // Brown headings
    height: 1.2,
  );

  static final TextStyle headingXSmall = GoogleFonts.rubik(
    fontSize: 18,
    fontWeight: FontWeight.bold,
    letterSpacing: -0.02,
    color: neutral1,
    height: 1.22,
  );

  static final TextStyle bodyLarge = GoogleFonts.openSans(
    fontSize: 18,
    fontWeight: FontWeight.normal,
    color: neutral2, // Dark text on light backgrounds
    height: 1.44,
  );

  static final TextStyle bodyMedium = GoogleFonts.openSans(
    fontSize: 16,
    fontWeight: FontWeight.normal,
    color: neutral2, // Dark text on light backgrounds
    height: 1.38,
  );

  static final TextStyle bodySmall = GoogleFonts.openSans(
    fontSize: 14,
    fontWeight: FontWeight.normal,
    color: neutral2, // Dark text on light backgrounds
    height: 1.29,
  );

  static final TextStyle labelLarge = GoogleFonts.openSans(
    fontSize: 18,
    fontWeight: FontWeight.bold,
    color: neutral1,
    height: 1.44,
  );

  static final TextStyle labelMedium = GoogleFonts.openSans(
    fontSize: 16,
    fontWeight: FontWeight.bold,
    color: neutral1,
    height: 1.38,
  );

  static final TextStyle labelSmall = GoogleFonts.openSans(
    fontSize: 14,
    fontWeight: FontWeight.bold,
    color: neutral1,
    height: 1.29,
  );

  // Light Theme Only (as per designer's vision)
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: const ColorScheme.light(
        primary: primary,
        onPrimary: Colors.white,
        primaryContainer: primaryLight,
        onPrimaryContainer: primaryDark,
        secondary: secondary,
        onSecondary: Colors.white,
        secondaryContainer: secondaryLight,
        onSecondaryContainer: secondary,
        tertiary: tertiary,
        onTertiary: neutral1,
        tertiaryContainer: tertiaryLight,
        onTertiaryContainer: tertiary,
        error: error,
        onError: Colors.white,
        errorContainer: error10,
        onErrorContainer: error,
        surface: Colors.white,
        onSurface: neutral1,
        surfaceContainerHighest: accent4,
        onSurfaceVariant: neutral2,
        outline: alternate,
        outlineVariant: Color(0xFFE0E0E0),
        inverseSurface: neutral1,
        onInverseSurface: Colors.white,
        inversePrimary: primaryLight,
        surfaceTint: primary,
      ),

      textTheme: TextTheme(
        displayLarge: headingLarge,
        displayMedium: headingMedium,
        displaySmall: headingSmall,
        headlineSmall: headingXSmall,
        bodyLarge: bodyLarge,
        bodyMedium: bodyMedium,
        bodySmall: bodySmall,
        labelLarge: labelLarge,
        labelMedium: labelMedium,
        labelSmall: labelSmall,
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          textStyle: GoogleFonts.openSans(fontWeight: FontWeight.bold),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: secondary,
          foregroundColor: Colors.white,
          textStyle: GoogleFonts.openSans(fontWeight: FontWeight.bold),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: const BorderSide(color: primary, width: 2),
          textStyle: GoogleFonts.openSans(fontWeight: FontWeight.bold),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),

      appBarTheme: AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: neutral1,
        elevation: 0,
        titleTextStyle: GoogleFonts.rubik(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: secondary, // Brown app bar titles
        ),
        iconTheme: const IconThemeData(color: neutral1),
      ),

      cardTheme: const CardThemeData(
        color: Colors.white,
        elevation: 2,
        margin: EdgeInsets.all(8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
      ),

      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: primary,
        unselectedItemColor: neutral2,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),

      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: alternate),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: alternate),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: error, width: 2),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        labelStyle: GoogleFonts.openSans(color: neutral2, fontSize: 16),
        hintStyle: GoogleFonts.openSans(color: neutral2, fontSize: 16),
      ),
    );
  }

  // Helper methods for site types - UNIFORM COLORS NOW
  static Color getSiteColor(String siteType) {
    // All sites use the same secondary brown color now
    return secondary;
  }

  static IconData getSiteIcon(String siteType) {
    switch (siteType.toLowerCase()) {
      case 'temple':
      case 'temple complex':
        return Icons.temple_hindu_outlined;
      case 'mosque':
        return Icons.mosque_outlined;
      case 'church':
        return Icons.church_outlined;
      case 'gurdwara':
        // No gurdwara glyph exists in Material Icons — temple_buddhist_outlined
        // would misrepresent Sikh architecture as Buddhist, so use the Nishan
        // Sahib flag (the actual visual marker of a gurdwara) instead.
        return Icons.flag_outlined;
      case 'monastery':
        return Icons.account_balance_outlined;
      case 'cave':
        return Icons.terrain_outlined;
      case 'stupa':
        return Icons.temple_buddhist_outlined;
      case 'tomb':
      case 'dargah':
        return Icons.mosque_outlined;
      case 'synagogue':
        return Icons.account_balance_outlined;
      case 'fire_temple':
        return Icons.local_fire_department_outlined;
      case 'stepwell':
        return Icons.water_outlined;
      case 'monument':
      case 'fort':
      case 'palace':
        return Icons.castle_outlined;
      case 'archaeological_site':
        return Icons.museum_outlined;
      case 'memorial':
        return Icons.history_edu_outlined;
      case 'observatory':
        return Icons.wb_sunny_outlined;
      // type_group ids (chip bar) — the granular cases above win for actual
      // `type` values, these cover callers passing a group id instead.
      case 'temples_sacred_sites':
        return Icons.temple_hindu_outlined;
      case 'gurdwaras':
        return Icons.flag_outlined;
      case 'mosques':
        return Icons.mosque_outlined;
      case 'churches':
        return Icons.church_outlined;
      case 'monasteries':
        return Icons.account_balance_outlined;
      case 'forts_palaces':
        return Icons.castle_outlined;
      case 'monuments_heritage':
        return Icons.domain_outlined;
      default:
        return Icons.domain_outlined;
    }
  }

  // Button styles matching design system
  static ButtonStyle primaryButton = ElevatedButton.styleFrom(
    backgroundColor: primary,
    foregroundColor: Colors.white,
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    textStyle: GoogleFonts.openSans(fontWeight: FontWeight.bold, fontSize: 16),
  );

  static ButtonStyle secondaryButton = OutlinedButton.styleFrom(
    foregroundColor: primary,
    side: const BorderSide(color: primary, width: 2),
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    textStyle: GoogleFonts.openSans(fontWeight: FontWeight.bold, fontSize: 16),
  );

  static ButtonStyle tertiaryButton = TextButton.styleFrom(
    foregroundColor: secondary,
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    textStyle: GoogleFonts.openSans(fontWeight: FontWeight.bold, fontSize: 16),
  );
}
