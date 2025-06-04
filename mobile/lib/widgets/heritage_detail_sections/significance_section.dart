import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/heritage_site.dart';
import '../../providers/language_provider.dart';
import '../../theme/heritage_theme.dart';
import '../../utils/strings.dart';

class SignificanceSection extends StatelessWidget {
  final HeritageSite site;

  const SignificanceSection({Key? key, required this.site}) : super(key: key);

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
    final significanceFields = site.allSignificanceFields;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // For each significance field, create a card
          ...significanceFields.entries
              .map((entry) {
                // Skip empty fields
                if (entry.value.isEmpty) return const SizedBox.shrink();

                // Get properly capitalized label with "Significance" included
                final titleKey = entry.key;
                String title = _getLocalizedString(context, titleKey);
                if (title.isNotEmpty) {
                  title = title[0].toUpperCase() + title.substring(1);

                  // Add the word "Significance" if it's not already included
                  final significanceWord = _getLocalizedString(
                    context,
                    'significance',
                  );
                  if (!title.toLowerCase().contains(
                    significanceWord.toLowerCase(),
                  )) {
                    title = "$title $significanceWord";
                  }
                }

                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: HeritageTheme.neutral2.withOpacity(0.2),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _getSignificanceIcon(entry.key),
                            color: _getSignificanceColor(entry.key),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              title,
                              style: HeritageTheme.headingSmall.copyWith(
                                color: _getSignificanceColor(entry.key),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        entry.value,
                        style: HeritageTheme.bodyMedium.copyWith(
                          height: 1.5,
                          color: HeritageTheme.textMedium,
                        ),
                      ),
                    ],
                  ),
                );
              })
              .where((widget) => widget is! SizedBox)
              .toList(),

          // Special features section
          if (site.significance.specialFeatures.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildSpecialFeaturesSection(context),
          ],
        ],
      ),
    );
  }

  Widget _buildSpecialFeaturesSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.star, color: HeritageTheme.secondary),
            const SizedBox(width: 8),
            Text(
              _getLocalizedString(context, 'special_features'),
              style: HeritageTheme.headingSmall.copyWith(
                color: HeritageTheme.secondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...site.significance.specialFeatures.map(
          (feature) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: HeritageTheme.neutral2.withOpacity(0.2),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: HeritageTheme.secondary.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.star,
                    color: HeritageTheme.secondary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        feature,
                        style: HeritageTheme.labelMedium.copyWith(
                          color: HeritageTheme.secondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _getLocalizedString(context, 'unique_characteristic'),
                        style: HeritageTheme.bodyMedium.copyWith(
                          color: HeritageTheme.textMedium,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Helper methods for significance icons and colors
  IconData _getSignificanceIcon(String key) {
    switch (key.toLowerCase()) {
      case 'religious':
        return Icons.temple_buddhist;
      case 'architectural':
        return Icons.architecture;
      case 'cultural':
        return Icons.diversity_3;
      case 'historical':
        return Icons.history_edu;
      case 'archaeological':
        return Icons.landscape;
      case 'educational':
        return Icons.school;
      default:
        return Icons.info;
    }
  }

  Color _getSignificanceColor(String key) {
    switch (key.toLowerCase()) {
      case 'religious':
        return HeritageTheme.primary;
      case 'architectural':
        return HeritageTheme.primaryLight;
      case 'cultural':
        return HeritageTheme.secondary;
      case 'historical':
        return HeritageTheme.secondary;
      case 'archaeological':
        return HeritageTheme.primary;
      case 'educational':
        return HeritageTheme.primaryLight;
      default:
        return HeritageTheme.neutral1;
    }
  }
}
