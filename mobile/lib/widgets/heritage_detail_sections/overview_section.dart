import 'package:flutter/material.dart';
import 'package:heritage_spot/widgets/heritage_detail_sections/section_card.dart';
import 'package:provider/provider.dart';

import '../../models/heritage_site.dart';
import '../../providers/language_provider.dart';
import '../../theme/heritage_theme.dart';
import '../../utils/strings.dart';

class OverviewSection extends StatelessWidget {
  final HeritageSite site;

  const OverviewSection({Key? key, required this.site}) : super(key: key);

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
          _buildFormattedParagraphs(context, site.brief),
          const SizedBox(height: 16),

          // Additional significance preview
          if (site.allSignificanceFields.entries.length > 1)
            SectionCard(
              title: _getLocalizedString(context, 'also_known_for'),
              icon: Icons.info_outlined,
              child: _buildSignificanceContent(context),
            ),

          const SizedBox(height: 16),

          // Location Details
          SectionCard(
            title: _getLocalizedString(context, 'location_details'),
            icon: Icons.location_on_outlined,
            child: _buildLocationContent(context),
          ),

          const SizedBox(height: 16),

          // Directional Significance
          if (site.location.directionalSignificance.isNotEmpty)
            SectionCard(
              title: _getLocalizedString(context, 'directional_significance'),
              icon: Icons.directions_outlined,
              child: _buildDirectionalContent(context),
            ),

          const SizedBox(height: 16),

          // Nearby Landmarks
          if (site.location.nearbyLandmarks.isNotEmpty)
            SectionCard(
              title: _getLocalizedString(context, 'nearby_landmarks'),
              icon: Icons.place_outlined,
              child: _buildNearbyLandmarksContent(context),
            ),
        ],
      ),
    );
  }

  Widget _buildFormattedParagraphs(BuildContext context, String answer) {
    List<String> paragraphs = [];

    if (answer.contains('  ') || answer.contains('..')) {
      paragraphs = answer.split(RegExp(r'(\s{2,}|\.\.)'));
    } else {
      List<String> sentences = answer.split(RegExp(r'(?<=[.!?])\s+'));

      for (int i = 0; i < sentences.length; i += 3) {
        int end = i + 3;
        if (end > sentences.length) end = sentences.length;
        paragraphs.add(sentences.sublist(i, end).join(' '));
      }
    }

    paragraphs = paragraphs.where((p) => p.trim().isNotEmpty).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children:
          paragraphs
              .map(
                (paragraph) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    paragraph.trim(),
                    style: HeritageTheme.bodyLarge.copyWith(
                      height: 1.5,
                      color: HeritageTheme.neutral2,
                    ),
                  ),
                ),
              )
              .toList(),
    );
  }

  Widget _buildSignificanceContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children:
          site.allSignificanceFields.entries
              .where(
                (entry) => entry.value != site.brief && entry.value.isNotEmpty,
              )
              .take(2)
              .map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        _getSignificanceIcon(entry.key),
                        color: HeritageTheme.primaryLight,
                        size: 18,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text:
                                    "${_getLocalizedString(context, entry.key).capitalize()}: ",
                                style: HeritageTheme.labelMedium.copyWith(
                                  color: HeritageTheme.primaryLight,
                                ),
                              ),
                              TextSpan(
                                text:
                                    entry.value.length > 120
                                        ? '${entry.value.substring(0, 120)}...'
                                        : entry.value,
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
                ),
              )
              .toList(),
    );
  }

  Widget _buildLocationContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.map_outlined, size: 16, color: HeritageTheme.info),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                site.location.address,
                style: HeritageTheme.bodyMedium.copyWith(
                  color: HeritageTheme.neutral2,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(Icons.height, size: 16, color: HeritageTheme.info),
            const SizedBox(width: 8),
            Text(
              '${_getLocalizedString(context, 'elevation')}: ${site.location.elevation} ${_getLocalizedString(context, 'meters')}',
              style: HeritageTheme.bodyMedium.copyWith(
                color: HeritageTheme.neutral2,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDirectionalContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children:
          site.location.directionalSignificance.entries
              .map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: HeritageTheme.primaryLight.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: HeritageTheme.primaryLight,
                            width: 1,
                          ),
                        ),
                        child: Text(
                          _getLocalizedString(context, entry.key).toUpperCase(),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: HeritageTheme.primaryLight,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          entry.value,
                          style: HeritageTheme.bodyMedium.copyWith(
                            color: HeritageTheme.neutral2,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
    );
  }

  Widget _buildNearbyLandmarksContent(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children:
          site.location.nearbyLandmarks
              .map(
                (landmark) => Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: HeritageTheme.primaryLight,
                      width: 1,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    landmark,
                    style: HeritageTheme.labelMedium.copyWith(
                      color: HeritageTheme.primaryLight,
                    ),
                  ),
                ),
              )
              .toList(),
    );
  }

  IconData _getSignificanceIcon(String key) {
    switch (key.toLowerCase()) {
      case 'architectural':
        return Icons.architecture_outlined;
      case 'cultural':
        return Icons.diversity_3_outlined;
      case 'religious':
        return Icons.temple_buddhist_outlined;
      case 'historical':
        return Icons.history_edu_outlined;
      default:
        return Icons.star_outline;
    }
  }
}

extension StringExtension on String {
  String capitalize() {
    return isNotEmpty ? '${this[0].toUpperCase()}${substring(1)}' : '';
  }
}
