import 'package:flutter/material.dart';
import 'package:heritage_spot/widgets/heritage_detail_sections/section_card.dart';
import 'package:provider/provider.dart';

import '../../models/heritage_site.dart';
import '../../providers/language_provider.dart';
import '../../theme/heritage_theme.dart';
import '../../utils/strings.dart';
import 'content_card.dart';
import 'progressive_text.dart';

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
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ContentCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon and title row
                Row(
                  children: [
                    Icon(
                      Icons.architecture_outlined,
                      color: HeritageTheme.primaryLight,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _getLocalizedString(context, 'style'),
                      style: HeritageTheme.labelMedium.copyWith(
                        color: HeritageTheme.primaryLight,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Content/Description
                Text(
                  site.architecture.style,
                  style: HeritageTheme.bodyMedium.copyWith(
                    height: 1.5,
                    color: HeritageTheme.neutral2,
                  ),
                ),
              ],
            ),
          ),

          // Each main structure gets its own SectionCard (like "Main Temple (Jagat Mandir)")
          ...site.architecture.mainStructures.map(
            (structure) => _buildStructureCard(context, structure),
          ),

          ContentCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon and title row
                Row(
                  children: [
                    Icon(
                      Icons.verified_outlined,
                      color: HeritageTheme.primaryLight,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _getLocalizedString(context, 'conservation_status'),
                      style: HeritageTheme.labelMedium.copyWith(
                        color: HeritageTheme.primaryLight,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Content/Description
                ProgressiveText(
                  site.architecture.conservationStatus,
                  style: HeritageTheme.bodyMedium.copyWith(
                    height: 1.5,
                    color: HeritageTheme.neutral2,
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
    return SectionCard(
      title: structure.name,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Description
          ProgressiveText(
            structure.description,
            style: HeritageTheme.bodyMedium.copyWith(
              height: 1.5,
              color: HeritageTheme.neutral2,
            ),
          ),

          // Significance
          if (structure.significance.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outlined, color: HeritageTheme.info, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text:
                              '${_getLocalizedString(context, 'significance')}: ',
                          style: HeritageTheme.labelMedium.copyWith(
                            color: HeritageTheme.neutral2,
                          ),
                        ),
                        TextSpan(
                          text: structure.significance,
                          style: HeritageTheme.bodyMedium.copyWith(
                            color: HeritageTheme.neutral2,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],

          // Features as chips (like in the deity forms)
          if (structure.features.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  structure.features
                      .map(
                        (feature) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: HeritageTheme.primaryLight,
                              width: 1,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle_outlined,
                                size: 14,
                                color: HeritageTheme.primaryLight,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  feature,
                                  style: HeritageTheme.labelSmall.copyWith(
                                    color: HeritageTheme.primaryLight,
                                  ),
                                  overflow: TextOverflow.visible,
                                  softWrap: true,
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
