import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/language_provider.dart';
import '../theme/heritage_theme.dart';
import '../utils/strings.dart';

class HeritageBurgerMenu extends StatelessWidget {
  final Function(int)? onNavigate;
  final int? currentTabIndex; // Add current tab index

  const HeritageBurgerMenu({Key? key, this.onNavigate, this.currentTabIndex})
    : super(key: key);

  String _getLocalizedString(BuildContext context, String key) {
    final languageProvider = Provider.of<LanguageProvider>(
      context,
      listen: false,
    );
    final languageCode = languageProvider.currentLanguage?.code ?? 'eng_Latn';
    return AppStrings.get(key, languageCode);
  }

  void _navigateToTab(BuildContext context, int tabIndex) {
    // Only navigate if we're not already on that tab
    if (currentTabIndex != tabIndex) {
      if (onNavigate != null) {
        onNavigate!(tabIndex);
      }
    }

    // Always close the drawer
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with Menu title and close button
            Container(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Menu title with hamburger icon
                  Row(
                    children: [
                      Icon(
                        Icons.menu,
                        color: HeritageTheme.secondary,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _getLocalizedString(context, "menu"),
                        style: HeritageTheme.headingMedium.copyWith(
                          color: HeritageTheme.secondary,
                        ),
                      ),
                    ],
                  ),
                  // Close button
                  InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: HeritageTheme.secondary,
                          width: 2,
                        ),
                      ),
                      child: Icon(
                        Icons.close,
                        color: HeritageTheme.secondary,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Menu Items
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _buildMenuItem(
                    context,
                    icon: Icons.home_outlined,
                    title: _getLocalizedString(context, 'home'),
                    isSelected: currentTabIndex == 0,
                    onTap: () => _navigateToTab(context, 0),
                  ),
                  _buildMenuDivider(),
                  _buildMenuItem(
                    context,
                    icon: Icons.place_outlined,
                    title: _getLocalizedString(context, 'regions'),
                    isSelected: currentTabIndex == 1,
                    onTap: () => _navigateToTab(context, 1),
                  ),
                  _buildMenuDivider(),
                  _buildMenuItem(
                    context,
                    icon: Icons.near_me_outlined,
                    title: _getLocalizedString(context, 'near_me'),
                    isSelected: currentTabIndex == 2,
                    onTap: () => _navigateToTab(context, 2),
                  ),
                  _buildMenuDivider(),
                  _buildMenuItem(
                    context,
                    icon: Icons.translate_outlined,
                    title: _getLocalizedString(context, 'language'),
                    isSelected: currentTabIndex == 3,
                    onTap: () => _navigateToTab(context, 3),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isSelected = false,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration:
            isSelected
                ? BoxDecoration(
                  color: HeritageTheme.primary.withOpacity(0.1),
                  border: Border(
                    right: BorderSide(color: HeritageTheme.primary, width: 4),
                  ),
                )
                : null,
        child: Row(
          children: [
            Icon(
              icon,
              color:
                  isSelected ? HeritageTheme.primary : HeritageTheme.neutral1,
              size: 24,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: HeritageTheme.bodyLarge.copyWith(
                  color:
                      isSelected
                          ? HeritageTheme.primary
                          : HeritageTheme.neutral1,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                ),
              ),
            ),
            if (!isSelected)
              Icon(
                Icons.chevron_right,
                color: HeritageTheme.neutral2,
                size: 24,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuDivider() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      height: 1,
      color: HeritageTheme.alternate,
    );
  }
}
