import 'package:flutter/material.dart';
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Site name
          Text(
            site.name,
            style: HeritageTheme.headingLarge.copyWith(
              color: HeritageTheme.secondary,
            ),
          ),
          const SizedBox(height: 16),

          // Brief description
          Text(
            site.brief,
            style: HeritageTheme.bodyLarge.copyWith(
              height: 1.5,
              color: HeritageTheme.textMedium,
            ),
          ),
          const SizedBox(height: 16),

          // Additional significance preview
          if (site.allSignificanceFields.entries.length > 1)
            _buildSignificancePreview(context),

          const SizedBox(height: 16),
          _buildLocationInfo(context),
          const SizedBox(height: 16),
          _buildNearbyLandmarks(context),
        ],
      ),
    );
  }

  Widget _buildSignificancePreview(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HeritageTheme.tertiaryLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: HeritageTheme.tertiary.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline,
                color: HeritageTheme.primary, // Primary instead of secondary
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                _getLocalizedString(context, 'also_known_for'),
                style: HeritageTheme.labelMedium.copyWith(
                  color: HeritageTheme.primary, // Primary instead of secondary
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...site.allSignificanceFields.entries
              .where(
                (entry) => entry.value != site.brief && entry.value.isNotEmpty,
              )
              .take(2)
              .map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(top: 4),
                        width: 4,
                        height: 4,
                        decoration: BoxDecoration(
                          color:
                              HeritageTheme
                                  .primary, // Primary instead of secondary
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: () {
                                  String label = _getLocalizedString(
                                    context,
                                    entry.key,
                                  );
                                  if (label.isNotEmpty) {
                                    label =
                                        label[0].toUpperCase() +
                                        label.substring(1);
                                  }
                                  return "$label: ";
                                }(),
                                style: HeritageTheme.labelSmall.copyWith(
                                  color:
                                      HeritageTheme
                                          .primary, // Primary instead of secondary
                                ),
                              ),
                              TextSpan(
                                text:
                                    entry.value.length > 120
                                        ? '${entry.value.substring(0, 120)}...'
                                        : entry.value,
                                style: HeritageTheme.bodySmall.copyWith(
                                  color: HeritageTheme.textMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildLocationInfo(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: HeritageTheme.primary.withOpacity(0.2),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: HeritageTheme.primary.withOpacity(0.05),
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
              Icon(Icons.location_on, size: 20, color: HeritageTheme.primary),
              const SizedBox(width: 8),
              Text(
                _getLocalizedString(context, 'location_details'),
                style: HeritageTheme.headingSmall.copyWith(
                  color: HeritageTheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.map, size: 16, color: HeritageTheme.neutral2),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  site.location.address,
                  style: HeritageTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.height, size: 16, color: HeritageTheme.neutral2),
              const SizedBox(width: 8),
              Text(
                '${_getLocalizedString(context, 'elevation')}: ${site.location.elevation}${_getLocalizedString(context, 'meters')}',
                style: HeritageTheme.bodyMedium,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNearbyLandmarks(BuildContext context) {
    if (site.location.nearbyLandmarks.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.place, size: 20, color: HeritageTheme.primary),
            const SizedBox(width: 8),
            Text(
              _getLocalizedString(context, 'nearby_landmarks'),
              style: HeritageTheme.headingSmall.copyWith(
                color: HeritageTheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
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
                        color:
                            HeritageTheme
                                .secondary, // Using secondary (brown) for uniform badges
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: HeritageTheme.secondary.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        landmark,
                        style: HeritageTheme.labelSmall.copyWith(
                          color: Colors.white, // White text on brown background
                        ),
                      ),
                    ),
                  )
                  .toList(),
        ),
      ],
    );
  }
}
