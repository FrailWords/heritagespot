import 'package:flutter/material.dart';

class HeritageTheme {
  // Primary colors
  static const Color primary = Color(0xFF8B4513); // Sandalwood
  static const Color secondary = Color(0xFF9B6A4F); // Lighter Sandalwood
  static const Color accent = Color(0xFFCD7F32); // Bronze

  // Status colors
  static const Color success = Color(0xFF38A169); // Green
  static const Color warning = Color(0xFFED8936); // Orange
  static const Color error = Color(0xFFE53E3E); // Red
  static const Color info = Color(0xFF4299E1); // Blue

  // Text colors
  static const Color textDark = Color(0xFF1A202C);
  static const Color textMedium = Color(0xFF4A5568);
  static const Color textLight = Color(0xFF718096);

  // Background and surface colors
  static const Color background = Color(0xFFF7FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color divider = Color(0xFFE2E8F0);

  // Site-specific theme colors
  static const Color templeColor = Color(0xFFD97706); // Amber
  static const Color mosqueColor = Color(0xFF10B981); // Emerald
  static const Color churchColor = Color(0xFF3B82F6); // Blue
  static const Color monumentColor = Color(0xFFD2B48C);

  // Language-specific colors
  static const Map<String, Color> languageColors = {
    'eng_Latn': Color(0xFF3B82F6), // English - Blue
    'hin_Deva': Color(0xFFD97706), // Hindi - Amber
    'tam_Taml': Color(0xFF7C3AED), // Tamil - Purple
    'ben_Beng': Color(0xFF059669), // Bengali - Green
    'tel_Telu': Color(0xFFE11D48), // Telugu - Pink
    'mar_Deva': Color(0xFFEAB308), // Marathi - Yellow
    'kan_Knda': Color(0xFFDB2777), // Kannada - Rose
    'mal_Mlym': Color(0xFF10B981), // Malayalam - Emerald
    'pan_Guru': Color(0xFF4F46E5), // Punjabi - Indigo
    'guj_Gujr': Color(0xFFF59E0B), // Gujarati - Amber
  };

  // Text styles
  static const TextStyle headingLarge = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.bold,
    color: textDark,
  );

  static const TextStyle headingMedium = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.bold,
    color: textDark,
  );

  static const TextStyle headingSmall = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.bold,
    color: textDark,
  );

  static const TextStyle bodyLarge = TextStyle(
    fontSize: 16,
    color: textDark,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontSize: 14,
    color: textDark,
  );

  static const TextStyle bodySmall = TextStyle(
    fontSize: 12,
    color: textMedium,
  );

  // Light theme data
  static final ThemeData lightTheme = ThemeData(
    primaryColor: primary,
    colorScheme: ColorScheme.light(
      primary: primary,
      secondary: secondary,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: textDark,
      elevation: 0,
    ),
    scaffoldBackgroundColor: background,
    textTheme: TextTheme(
      displayLarge: headingLarge,
      displayMedium: headingMedium,
      displaySmall: headingSmall,
      bodyLarge: bodyLarge,
      bodyMedium: bodyMedium,
      bodySmall: bodySmall,
    ),
  );

  // Get color based on site type
  static Color getSiteColor(String siteType) {
    switch (siteType) {
      case 'temple':
        return templeColor;
      case 'mosque':
        return mosqueColor;
      case 'church':
        return churchColor;
      case 'monument':
        return monumentColor;
      default:
        return primary;
    }
  }

  // Get icon based on site type
  static IconData getSiteIcon(String siteType) {
    switch (siteType) {
      case 'temple':
        return Icons.temple_hindu;
      case 'mosque':
        return Icons.mosque;
      case 'church':
        return Icons.church;
      case 'monument':
        return Icons.castle;
      default:
        return Icons.location_on;
    }
  }
}