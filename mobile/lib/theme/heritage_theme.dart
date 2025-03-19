// This file provides a consistent design system for HeritageSpot with a coherent color palette
// and component styles. It replaces the scattered colors throughout the app with a centralized theme.

import 'package:flutter/material.dart';

class HeritageTheme {
  // PRIMARY COLORS - Earthy, warm tones that evoke heritage and tradition
  static const Color primary = Color(0xFF8F5A3E);       // Warm brown - sandalwood
  static const Color secondary = Color(0xFFAB7954);     // Lighter brown - marigold
  static const Color accent = Color(0xFFE29837);        // Deep amber - turmeric
  static const Color background = Color(0xFFF9F5F0);    // Cream - parchment

  // NEUTRAL COLORS
  static const Color textDark = Color(0xFF2D2A26);      // Almost black
  static const Color textMedium = Color(0xFF5E5B58);    // Medium gray
  static const Color textLight = Color(0xFF9B948E);     // Light gray
  static const Color divider = Color(0xFFE1DCD4);       // Very light gray/beige

  // SITE TYPE COLORS - For different types of heritage sites
  static const Color templeColor = Color(0xFFE67E22);    // Orange
  static const Color mosqueColor = Color(0xFF2980B9);    // Blue
  static const Color churchColor = Color(0xFF8E44AD);    // Purple
  static const Color fortColor = Color(0xFF16A085);      // Teal
  static const Color palaceColor = Color(0xFFC0392B);    // Red

  // REGION COLORS - Updated to be more harmonious
  static const Color southIndiaColor = Color(0xFFD35400);  // Deep orange
  static const Color northIndiaColor = Color(0xFF2471A3);  // Deep blue
  static const Color eastIndiaColor = Color(0xFF27AE60);   // Deep green
  static const Color westIndiaColor = Color(0xFF884EA0);   // Deep purple
  static const Color centralIndiaColor = Color(0xFFC0392B); // Deep red

  // STATUS COLORS
  static const Color success = Color(0xFF2ECC71);      // Green
  static const Color warning = Color(0xFFF39C12);      // Amber
  static const Color error = Color(0xFFE74C3C);        // Red
  static const Color info = Color(0xFF3498DB);         // Blue

  // LANGUAGE INDICATOR COLORS
  static Map<String, Color> languageColors = {
    'eng_Latn': Color(0xFF3498DB),    // English - Blue
    'hin_Deva': Color(0xFFE67E22),    // Hindi - Orange
    'tam_Taml': Color(0xFFE74C3C),    // Tamil - Red
    'tel_Telu': Color(0xFF9B59B6),    // Telugu - Purple
    'kan_Knda': Color(0xFF2ECC71),    // Kannada - Green
    'mal_Mlym': Color(0xFF16A085),    // Malayalam - Teal
    'mar_Deva': Color(0xFFD35400),    // Marathi - Deep Orange
    'ben_Beng': Color(0xFF3A539B),    // Bengali - Indigo
    'guj_Gujr': Color(0xFFF39C12),    // Gujarati - Amber
  };

  // Get site color based on type
  static Color getSiteColor(String siteType) {
    switch (siteType.toLowerCase()) {
      case 'temple':
        return templeColor;
      case 'mosque':
        return mosqueColor;
      case 'church':
        return churchColor;
      case 'fort':
        return fortColor;
      case 'palace':
        return palaceColor;
      default:
        return primary; // Default to app primary color
    }
  }

  // Get site icon based on type
  static IconData getSiteIcon(String siteType) {
    switch (siteType.toLowerCase()) {
      case 'temple':
        return Icons.temple_hindu;
      case 'mosque':
        return Icons.mosque;
      case 'church':
        return Icons.church;
      case 'fort':
        return Icons.domain;
      case 'palace':
        return Icons.account_balance;
      default:
        return Icons.location_on;
    }
  }

  // TEXT STYLES
  static const TextStyle headingLarge = TextStyle(
    fontFamily: 'Poppins',
    fontSize: 24.0,
    fontWeight: FontWeight.bold,
    color: textDark,
  );

  static const TextStyle headingMedium = TextStyle(
    fontFamily: 'Poppins',
    fontSize: 20.0,
    fontWeight: FontWeight.bold,
    color: textDark,
  );

  static const TextStyle headingSmall = TextStyle(
    fontFamily: 'Poppins',
    fontSize: 18.0,
    fontWeight: FontWeight.bold,
    color: textDark,
  );

  static const TextStyle bodyLarge = TextStyle(
    fontFamily: 'Poppins',
    fontSize: 16.0,
    color: textDark,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamily: 'Poppins',
    fontSize: 14.0,
    color: textDark,
  );

  static const TextStyle bodySmall = TextStyle(
    fontFamily: 'Poppins',
    fontSize: 12.0,
    color: textMedium,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: 'Poppins',
    fontSize: 12.0,
    fontWeight: FontWeight.w500,
    color: textLight,
  );

  // THEME DATA
  static ThemeData get lightTheme {
    return ThemeData(
      primaryColor: primary,
      primarySwatch: MaterialColor(primary.value, _getSwatch(primary)),
      scaffoldBackgroundColor: background,
      fontFamily: 'Poppins',

      // App Bar Theme
      appBarTheme: AppBarTheme(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: textDark,
        titleTextStyle: headingMedium,
        iconTheme: IconThemeData(color: textDark),
      ),

      // Card Theme
      cardTheme: CardTheme(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        color: Colors.white,
      ),

      // Button Themes
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          foregroundColor: Colors.white,
          backgroundColor: primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: BorderSide(color: primary, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),

      // Input Theme
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: primary, width: 2),
        ),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),

      // Chip Theme
      chipTheme: ChipThemeData(
        backgroundColor: primary.withOpacity(0.1),
        disabledColor: divider,
        selectedColor: primary.withOpacity(0.2),
        secondarySelectedColor: primary,
        padding: EdgeInsets.all(8),
        labelStyle: TextStyle(color: primary),
        secondaryLabelStyle: TextStyle(color: Colors.white),
        brightness: Brightness.light,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),

      // Icon Theme
      iconTheme: IconThemeData(
        color: primary,
        size: 24,
      ),

      // Bottom Navigation Theme
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: primary,
        unselectedItemColor: textLight,
        elevation: 8,
        type: BottomNavigationBarType.fixed,
      ),

      // Tab Bar Theme
      tabBarTheme: TabBarTheme(
        labelColor: primary,
        unselectedLabelColor: textLight,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: primary, width: 2),
          ),
        ),
      ),

      // Divider Theme
      dividerTheme: DividerThemeData(
        color: divider,
        thickness: 1,
        space: 1,
      ),

      // Dialog Theme
      dialogTheme: DialogTheme(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        elevation: 4,
      ),
    );
  }

  // Helper method to generate MaterialColor swatch from a single color
  static Map<int, Color> _getSwatch(Color color) {
    final hslColor = HSLColor.fromColor(color);
    final lightness = hslColor.lightness;

    // Generate swatches by adjusting lightness
    return {
      50: hslColor.withLightness((lightness + 0.4).clamp(0.0, 1.0)).toColor(),
      100: hslColor.withLightness((lightness + 0.3).clamp(0.0, 1.0)).toColor(),
      200: hslColor.withLightness((lightness + 0.2).clamp(0.0, 1.0)).toColor(),
      300: hslColor.withLightness((lightness + 0.1).clamp(0.0, 1.0)).toColor(),
      400: hslColor.withLightness((lightness + 0.05).clamp(0.0, 1.0)).toColor(),
      500: color, // Primary color
      600: hslColor.withLightness((lightness - 0.05).clamp(0.0, 1.0)).toColor(),
      700: hslColor.withLightness((lightness - 0.1).clamp(0.0, 1.0)).toColor(),
      800: hslColor.withLightness((lightness - 0.2).clamp(0.0, 1.0)).toColor(),
      900: hslColor.withLightness((lightness - 0.3).clamp(0.0, 1.0)).toColor(),
    };
  }
}

// Reusable components that use the theme
class HeritagePillButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final IconData? icon;
  final Color? color;

  const HeritagePillButton({
    Key? key,
    required this.text,
    required this.onPressed,
    this.icon,
    this.color,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final buttonColor = color ?? HeritageTheme.primary;

    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: buttonColor,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18),
            SizedBox(width: 8),
          ],
          Text(text),
        ],
      ),
    );
  }
}

class HeritageCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? content;
  final List<Widget>? actions;
  final String? imageUrl;
  final String siteType;

  const HeritageCard({
    Key? key,
    required this.title,
    this.subtitle,
    this.content,
    this.actions,
    this.imageUrl,
    this.siteType = 'temple',
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final typeColor = HeritageTheme.getSiteColor(siteType);
    final typeIcon = HeritageTheme.getSiteIcon(siteType);

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (imageUrl != null)
            ClipRRect(
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              child: Stack(
                children: [
                  Image.asset(
                    imageUrl!,
                    width: double.infinity,
                    height: 180,
                    fit: BoxFit.cover,
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: typeColor.withOpacity(0.8),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(typeIcon, color: Colors.white, size: 16),
                          SizedBox(width: 4),
                          Text(
                            siteType.toUpperCase(),
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: HeritageTheme.headingMedium),
                if (subtitle != null) ...[
                  SizedBox(height: 4),
                  Text(subtitle!, style: HeritageTheme.bodyMedium),
                ],
                if (content != null) ...[
                  SizedBox(height: 12),
                  content!,
                ],
              ],
            ),
          ),
          if (actions != null && actions!.isNotEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: actions!,
              ),
            ),
        ],
      ),
    );
  }
}

class HeritageSectionHeader extends StatelessWidget {
  final String title;
  final Color? color;
  final IconData? icon;

  const HeritageSectionHeader({
    Key? key,
    required this.title,
    this.color,
    this.icon,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final headerColor = color ?? HeritageTheme.primary;

    return Container(
      margin: EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, color: headerColor, size: 20),
                SizedBox(width: 8),
              ],
              Expanded(
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: headerColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: headerColor.withOpacity(0.3), width: 1.5),
                  ),
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: headerColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Divider(color: headerColor.withOpacity(0.3), thickness: 1.0),
        ],
      ),
    );
  }
}

// Responsive grid layout for heritage sites
class HeritageGrid extends StatelessWidget {
  final List<Widget> children;
  final double spacing;

  const HeritageGrid({
    Key? key,
    required this.children,
    this.spacing = 16.0,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Determine number of columns based on screen width
        int columnCount = constraints.maxWidth ~/ 300;
        if (columnCount < 1) columnCount = 1;

        return GridView.builder(
          padding: EdgeInsets.all(spacing),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columnCount,
            childAspectRatio: 0.8,
            crossAxisSpacing: spacing,
            mainAxisSpacing: spacing,
          ),
          itemCount: children.length,
          itemBuilder: (context, index) => children[index],
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
        );
      },
    );
  }
}

// Badge to show the heritage site type
class HeritageTypeBadge extends StatelessWidget {
  final String siteType;
  final double size;

  const HeritageTypeBadge({
    Key? key,
    required this.siteType,
    this.size = 1.0,  // Scale factor
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final typeColor = HeritageTheme.getSiteColor(siteType);
    final typeIcon = HeritageTheme.getSiteIcon(siteType);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 8 * size,
        vertical: 4 * size,
      ),
      decoration: BoxDecoration(
        color: typeColor.withOpacity(0.8),
        borderRadius: BorderRadius.circular(12 * size),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            typeIcon,
            color: Colors.white,
            size: 16 * size,
          ),
          SizedBox(width: 4 * size),
          Text(
            siteType.toUpperCase(),
            style: TextStyle(
              color: Colors.white,
              fontSize: 12 * size,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}