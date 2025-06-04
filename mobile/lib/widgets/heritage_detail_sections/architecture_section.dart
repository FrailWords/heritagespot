import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/heritage_site.dart';
import '../../providers/language_provider.dart';
import '../../theme/heritage_theme.dart';
import '../../utils/strings.dart';

class ArchitectureSection extends StatelessWidget {
  final HeritageSite site;

  const ArchitectureSection({Key? key, required this.site}) : super(key: key);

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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Architecture style header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: HeritageTheme.tertiaryLight, // Light background
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: HeritageTheme.tertiary.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.architecture,
                  color:
                      HeritageTheme
                          .secondary, // Secondary (brown) for consistency
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${_getLocalizedString(context, 'style')}: ${site.architecture.style}',
                    style: HeritageTheme.labelMedium.copyWith(
                      color:
                          HeritageTheme
                              .secondary, // Secondary (brown) for consistency
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Main structures
          ...site.architecture.mainStructures.map(
            (structure) => _buildStructureCard(context, structure),
          ),

          const SizedBox(height: 16),

          // Conservation status
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: HeritageTheme.tertiaryLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: HeritageTheme.tertiary.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.verified,
                  color:
                      HeritageTheme
                          .success, // Use success green for verified status
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${_getLocalizedString(context, 'conservation_status')}: ${site.architecture.conservationStatus}',
                    style: HeritageTheme.labelMedium.copyWith(
                      color:
                          HeritageTheme
                              .success, // Success green for conservation
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStructureCard(BuildContext context, Structure structure) {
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
          // Structure name
          Text(
            structure.name,
            style: HeritageTheme.headingSmall.copyWith(
              color: HeritageTheme.secondary,
            ),
          ),
          const SizedBox(height: 12),

          // Description
          Text(
            structure.description,
            style: HeritageTheme.bodyMedium.copyWith(
              height: 1.5,
              color: HeritageTheme.textMedium,
            ),
          ),
          const SizedBox(height: 12),

          // Significance
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: HeritageTheme.tertiaryLight,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: HeritageTheme.tertiary.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  color: HeritageTheme.secondary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${_getLocalizedString(context, 'significance')}: ${structure.significance}',
                    style: HeritageTheme.bodyMedium.copyWith(
                      color: HeritageTheme.secondary,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Features
          if (structure.features.isNotEmpty) ...[
            Text(
              _getLocalizedString(context, 'features'),
              style: HeritageTheme.labelSmall.copyWith(
                color: HeritageTheme.neutral1,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  structure.features
                      .map(
                        (feature) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: HeritageTheme.primaryLight.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: HeritageTheme.primaryLight.withOpacity(
                                0.3,
                              ),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle,
                                size: 14,
                                color: HeritageTheme.primary,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  feature,
                                  style: HeritageTheme.labelSmall.copyWith(
                                    color: HeritageTheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
            ),
          ],
        ],
      ),
    );
  }
}
