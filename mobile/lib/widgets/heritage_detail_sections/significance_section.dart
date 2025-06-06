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
          // For each significance field, create a simple section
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _getSignificanceIcon(entry.key),
                            color: HeritageTheme.info,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              title,
                              style: HeritageTheme.headingSmall.copyWith(
                                color: HeritageTheme.info,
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
                          color: HeritageTheme.neutral2,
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
            Icon(Icons.star, color: HeritageTheme.info),
            const SizedBox(width: 8),
            Text(
              _getLocalizedString(context, 'special_features'),
              style: HeritageTheme.headingSmall.copyWith(
                color: HeritageTheme.info,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...site.significance.specialFeatures.map(
          (feature) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(Icons.star, color: HeritageTheme.info, size: 16),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        feature,
                        style: HeritageTheme.labelMedium.copyWith(
                          color: HeritageTheme.info,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _getLocalizedString(context, 'unique_characteristic'),
                        style: HeritageTheme.bodyMedium.copyWith(
                          color: HeritageTheme.neutral2,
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

  // Helper methods for significance icons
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
}
