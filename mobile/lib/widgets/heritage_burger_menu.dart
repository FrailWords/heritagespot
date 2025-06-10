import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/language_provider.dart';
import '../theme/heritage_theme.dart';
import '../utils/strings.dart';

class HeritageBurgerMenu extends StatelessWidget {
  final Function(int)? onNavigate;

  const HeritageBurgerMenu({Key? key, this.onNavigate}) : super(key: key);

  String _getLocalizedString(BuildContext context, String key) {
    final languageProvider = Provider.of<LanguageProvider>(
      context,
      listen: false,
    );
    final languageCode = languageProvider.currentLanguage?.code ?? 'eng_Latn';
    return AppStrings.get(key, languageCode);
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
                    onTap: () {
                      if (onNavigate != null) {
                        onNavigate!(0); // Navigate to Home tab
                      }
                      Navigator.of(context).pop();
                    },
                  ),
                  _buildMenuDivider(),
                  _buildMenuItem(
                    context,
                    icon: Icons.place_outlined,
                    title: _getLocalizedString(context, 'regions'),
                    onTap: () {
                      if (onNavigate != null) {
                        onNavigate!(1); // Navigate to Regions tab
                      }
                      Navigator.of(context).pop();
                    },
                  ),
                  _buildMenuDivider(),
                  _buildMenuItem(
                    context,
                    icon: Icons.near_me_outlined,
                    title: _getLocalizedString(context, 'near_me'),
                    onTap: () {
                      if (onNavigate != null) {
                        onNavigate!(2); // Navigate to Near Me tab
                      }
                      Navigator.of(context).pop();
                    },
                  ),
                  _buildMenuDivider(),
                  _buildMenuItem(
                    context,
                    icon: Icons.translate_outlined,
                    title: _getLocalizedString(context, 'language'),
                    onTap: () {
                      if (onNavigate != null) {
                        onNavigate!(3); // Navigate to Language tab
                      }
                      Navigator.of(context).pop();
                    },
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
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Icon(icon, color: HeritageTheme.neutral1, size: 24),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: HeritageTheme.bodyLarge.copyWith(
                  color: HeritageTheme.neutral1,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Icon(Icons.chevron_right, color: HeritageTheme.neutral2, size: 24),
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
