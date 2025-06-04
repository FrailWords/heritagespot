import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/heritage_site.dart';
import '../../providers/language_provider.dart';
import '../../theme/heritage_theme.dart';
import '../../utils/strings.dart';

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
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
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

  Widget _buildDeityCard(BuildContext context, Deity deity) {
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
          // Deity name
          Row(
            children: [
              Icon(
                Icons.auto_awesome,
                color:
                    HeritageTheme
                        .secondary, // Secondary (brown) for consistency
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  deity.name,
                  style: HeritageTheme.headingSmall.copyWith(
                    color: HeritageTheme.secondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Description
          Text(
            deity.description,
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
                  color: HeritageTheme.primary, // Primary for info icons
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${_getLocalizedString(context, 'significance')}: ${deity.significance}',
                    style: HeritageTheme.bodyMedium.copyWith(
                      color:
                          HeritageTheme
                              .primary, // Primary for significance text
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Forms
          if (deity.forms.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildDeityForms(context, deity),
          ],

          // Special days
          if (deity.specialDays.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildSpecialDays(context, deity.specialDays),
          ],
        ],
      ),
    );
  }

  Widget _buildSaintCard(BuildContext context, Saint saint) {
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
          // Saint name and period
          Row(
            children: [
              Icon(
                Icons.person,
                color:
                    HeritageTheme
                        .secondary, // Secondary (brown) for consistency
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      saint.name,
                      style: HeritageTheme.headingSmall.copyWith(
                        color: HeritageTheme.secondary,
                      ),
                    ),
                    Text(
                      saint.period,
                      style: HeritageTheme.bodySmall.copyWith(
                        color: HeritageTheme.neutral2,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Description
          Text(
            saint.description,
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
                    '${_getLocalizedString(context, 'significance')}: ${saint.significance}',
                    style: HeritageTheme.bodyMedium.copyWith(
                      color: HeritageTheme.secondary,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Special days
          if (saint.specialDays.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildSpecialDays(context, saint.specialDays),
          ],
        ],
      ),
    );
  }

  Widget _buildHistoricalFigureCard(
    BuildContext context,
    HistoricalFigure figure,
  ) {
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
          // Figure name and title
          Row(
            children: [
              Icon(
                Icons.history_edu,
                color:
                    HeritageTheme
                        .secondary, // Secondary (brown) for consistency
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      figure.name,
                      style: HeritageTheme.headingSmall.copyWith(
                        color: HeritageTheme.secondary,
                      ),
                    ),
                    Text(
                      figure.title,
                      style: HeritageTheme.bodySmall.copyWith(
                        color: HeritageTheme.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Period badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: HeritageTheme.primaryLight.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              figure.period,
              style: HeritageTheme.labelSmall.copyWith(
                color: HeritageTheme.primary,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Description
          Text(
            figure.description,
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
                    '${_getLocalizedString(context, 'significance')}: ${figure.significance}',
                    style: HeritageTheme.bodyMedium.copyWith(
                      color: HeritageTheme.secondary,
                      fontStyle: FontStyle.italic,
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

  Widget _buildDeityForms(BuildContext context, Deity deity) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.style, size: 16, color: HeritageTheme.primary),
            const SizedBox(width: 8),
            Text(
              '${_getLocalizedString(context, 'forms')}:',
              style: HeritageTheme.labelSmall.copyWith(
                color: HeritageTheme.neutral1,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children:
              deity.forms
                  .map(
                    (form) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: HeritageTheme.primaryLight.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: HeritageTheme.primaryLight.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        form,
                        style: HeritageTheme.labelSmall.copyWith(
                          color: HeritageTheme.primary,
                        ),
                      ),
                    ),
                  )
                  .toList(),
        ),
      ],
    );
  }

  Widget _buildSpecialDays(
    BuildContext context,
    Map<String, String> specialDays,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.event, size: 16, color: HeritageTheme.primary),
            const SizedBox(width: 8),
            Text(
              '${_getLocalizedString(context, 'special_days')}:',
              style: HeritageTheme.labelSmall.copyWith(
                color: HeritageTheme.neutral1,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...specialDays.entries.map(
          (entry) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: HeritageTheme.tertiaryLight,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${entry.key}: ',
                  style: HeritageTheme.labelSmall.copyWith(
                    color: HeritageTheme.secondary,
                  ),
                ),
                Expanded(
                  child: Text(
                    entry.value,
                    style: HeritageTheme.bodySmall.copyWith(
                      color: HeritageTheme.textMedium,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
