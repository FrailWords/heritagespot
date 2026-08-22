import 'package:flutter/material.dart';
import 'package:heritage_spot/widgets/heritage_detail_sections/section_card.dart';
import 'package:provider/provider.dart';

import '../../models/heritage_site.dart';
import '../../providers/language_provider.dart';
import '../../theme/heritage_theme.dart';
import '../../utils/strings.dart';
import 'progressive_text.dart';

class DeitiesSection extends StatelessWidget {
  final HeritageSite site;
  final bool showSaints;
  final bool showHistoricalFigures;

  const DeitiesSection({
    Key? key,
    required this.site,
    this.showSaints = false,
    this.showHistoricalFigures = false,
  }) : super(key: key);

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
        children: [
          if (showSaints)
            ...site.saints.map((saint) => _buildSaintCard(context, saint)),
          if (showHistoricalFigures)
            ...site.historicalFigures.map(
              (figure) => _buildHistoricalFigureCard(context, figure),
            ),
          if (!showSaints && !showHistoricalFigures)
            ...site.deities.map((deity) => _buildDeityCard(context, deity)),
        ],
      ),
    );
  }

  // Each deity gets its own SectionCard (like "Lord Dwarkadheesh (Krishna)")
  Widget _buildDeityCard(BuildContext context, Deity deity) {
    return SectionCard(
      title: deity.name,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Description
          ProgressiveText(
            deity.description,
            style: HeritageTheme.bodyMedium.copyWith(
              height: 1.5,
              color: HeritageTheme.neutral2,
            ),
          ),

          // Significance
          if (deity.significance.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: HeritageTheme.info, size: 20),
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
                          text: deity.significance,
                          style: HeritageTheme.bodyMedium.copyWith(
                            color: HeritageTheme.neutral2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],

          // Forms (as chips like in screenshot)
          if (deity.forms.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  deity.forms
                      .map(
                        (form) => Container(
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
                          child: Text(
                            form,
                            style: HeritageTheme.labelSmall.copyWith(
                              color: HeritageTheme.primaryLight,
                            ),
                          ),
                        ),
                      )
                      .toList(),
            ),
          ],

          // Special days (structured list like in screenshot)
          if (deity.specialDays.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(Icons.event, color: HeritageTheme.info, size: 16),
                const SizedBox(width: 8),
                Text(
                  '${_getLocalizedString(context, 'special_days')}:',
                  style: HeritageTheme.labelMedium.copyWith(
                    color: HeritageTheme.neutral2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...deity.specialDays.entries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: '${entry.key}: ',
                        style: HeritageTheme.labelSmall.copyWith(
                          color: HeritageTheme.neutral2,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextSpan(
                        text: entry.value,
                        style: HeritageTheme.bodySmall.copyWith(
                          color: HeritageTheme.neutral2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSaintCard(BuildContext context, Saint saint) {
    return SectionCard(
      title: saint.name,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Period
          Text(
            saint.period,
            style: HeritageTheme.bodySmall.copyWith(
              color: HeritageTheme.neutral2,
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 12),

          // Description
          ProgressiveText(
            saint.description,
            style: HeritageTheme.bodyMedium.copyWith(
              height: 1.5,
              color: HeritageTheme.neutral2,
            ),
          ),

          // Significance
          if (saint.significance.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: HeritageTheme.info, size: 20),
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
                          text: saint.significance,
                          style: HeritageTheme.bodyMedium.copyWith(
                            color: HeritageTheme.neutral2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],

          // Special days
          if (saint.specialDays.isNotEmpty) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(Icons.event, color: HeritageTheme.info, size: 16),
                const SizedBox(width: 8),
                Text(
                  '${_getLocalizedString(context, 'special_days')}:',
                  style: HeritageTheme.labelMedium.copyWith(
                    color: HeritageTheme.neutral2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...saint.specialDays.entries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: '${entry.key}: ',
                        style: HeritageTheme.labelSmall.copyWith(
                          color: HeritageTheme.neutral2,
                        ),
                      ),
                      TextSpan(
                        text: entry.value,
                        style: HeritageTheme.bodySmall.copyWith(
                          color: HeritageTheme.neutral2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHistoricalFigureCard(
    BuildContext context,
    HistoricalFigure figure,
  ) {
    return SectionCard(
      title: figure.name,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title and period
          Text(
            figure.title,
            style: HeritageTheme.bodySmall.copyWith(
              color: HeritageTheme.neutral2,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),

          // Period badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              border: Border.all(color: HeritageTheme.primaryLight, width: 1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              figure.period,
              style: HeritageTheme.labelSmall.copyWith(
                color: HeritageTheme.primaryLight,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Description
          ProgressiveText(
            figure.description,
            style: HeritageTheme.bodyMedium.copyWith(
              height: 1.5,
              color: HeritageTheme.neutral2,
            ),
          ),

          // Significance
          if (figure.significance.isNotEmpty) ...[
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
                          text: figure.significance,
                          style: HeritageTheme.bodyMedium.copyWith(
                            color: HeritageTheme.neutral2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
