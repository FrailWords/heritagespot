import 'package:flutter/material.dart';
import 'package:heritage_spot/widgets/heritage_detail_sections/section_card.dart';
import 'package:provider/provider.dart';

import '../../models/heritage_site.dart';
import '../../providers/language_provider.dart';
import '../../theme/heritage_theme.dart';
import '../../utils/strings.dart';

class RitualsSection extends StatelessWidget {
  final HeritageSite site;

  const RitualsSection({Key? key, required this.site}) : super(key: key);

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
    final timingPeriods = site.visitingInfo.getAvailablePeriods();

    if (timingPeriods.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Display all relevant timing periods as separate cards
          for (var period in timingPeriods) ...[
            _buildTimingCard(
              context,
              period,
              site.visitingInfo.timings[period],
            ),
            const SizedBox(height: 16),
          ],

          // Handle daily_masses separately if not already covered
          if (site.visitingInfo.timings.containsKey('daily_masses') &&
              !timingPeriods.contains('daily')) ...[
            _buildDailyMassesCard(context, site),
            const SizedBox(height: 16),
          ],

          // Handle festival_season separately
          if (site.visitingInfo.timings.containsKey('festival_season'))
            _buildFestivalSeasonCard(context, site),
        ],
      ),
    );
  }

  Widget _buildTimingCard(
    BuildContext context,
    String period,
    dynamic timingData,
  ) {
    // Get opening and closing times
    final openTime = site.visitingInfo.getOpeningTime(period);
    final closeTime = site.visitingInfo.getClosingTime(period);

    // Get all services including masses for churches
    final allServices = site.visitingInfo.getAllServices(period);

    // Select appropriate icon
    final icon =
        period == 'morning'
            ? Icons.wb_sunny_outlined
            : period == 'evening'
            ? Icons.nightlight_round_outlined
            : period == 'sunday'
            ? Icons.calendar_today_outlined
            : period == 'weekdays'
            ? Icons.view_week_outlined
            : Icons.access_time_outlined;

    final title =
        '${_getLocalizedString(context, period.toLowerCase())}: $openTime - $closeTime';

    return SectionCard(
      title: title,
      icon: icon,
      child:
          allServices.isNotEmpty
              ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    site.isChurch
                        ? _getLocalizedString(context, 'services')
                        : _getLocalizedString(context, 'special_rituals'),
                    style: HeritageTheme.labelSmall.copyWith(
                      color: HeritageTheme.neutral2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...allServices.map(
                    (service) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Icon(
                            service.toLowerCase().contains(
                                  _getLocalizedString(
                                    context,
                                    'mass',
                                  ).toLowerCase(),
                                )
                                ? Icons.church_outlined
                                : service.toLowerCase().contains(
                                  _getLocalizedString(
                                    context,
                                    'novena',
                                  ).toLowerCase(),
                                )
                                ? Icons.bookmark_outlined
                                : Icons.auto_awesome_outlined,
                            size: 14,
                            color: HeritageTheme.primaryLight,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              service,
                              style: HeritageTheme.bodySmall.copyWith(
                                color: HeritageTheme.neutral2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              )
              : const SizedBox(height: 0), // Empty content if no services
    );
  }

  Widget _buildDailyMassesCard(BuildContext context, HeritageSite site) {
    final masses = site.visitingInfo.timings['daily_masses'];
    if (masses == null || !(masses is List) || masses.isEmpty) {
      return const SizedBox.shrink();
    }

    return SectionCard(
      title: _getLocalizedString(context, 'daily_masses'),
      icon: Icons.church_outlined,
      child: Column(
        children:
            List<String>.from(masses)
                .map(
                  (mass) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        Icon(
                          Icons.access_time_outlined,
                          size: 14,
                          color: HeritageTheme.primaryLight,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            mass,
                            style: HeritageTheme.bodySmall.copyWith(
                              color: HeritageTheme.neutral2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
      ),
    );
  }

  Widget _buildFestivalSeasonCard(BuildContext context, HeritageSite site) {
    final festivalSeason = site.visitingInfo.timings['festival_season'];
    if (festivalSeason == null || !(festivalSeason is Map)) {
      return const SizedBox.shrink();
    }

    return SectionCard(
      title: _getLocalizedString(context, 'festival_season'),
      icon: Icons.celebration_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Festival timing
          if (festivalSeason['timing'] != null) ...[
            Row(
              children: [
                Icon(
                  Icons.date_range_outlined,
                  size: 14,
                  color: HeritageTheme.primaryLight,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${_getLocalizedString(context, 'timing')}: ${festivalSeason['timing']}',
                    style: HeritageTheme.bodySmall.copyWith(
                      color: HeritageTheme.neutral2,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],

          // Festival services
          if (festivalSeason['services'] != null) ...[
            Row(
              children: [
                Icon(
                  Icons.event_outlined,
                  size: 14,
                  color: HeritageTheme.primaryLight,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${_getLocalizedString(context, 'services')}: ${festivalSeason['services']}',
                    style: HeritageTheme.bodySmall.copyWith(
                      color: HeritageTheme.neutral2,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],

          // Crowd advisory
          if (festivalSeason['crowd_advisory'] != null) ...[
            Row(
              children: [
                Icon(
                  Icons.groups_outlined,
                  size: 14,
                  color: HeritageTheme.primaryLight,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    festivalSeason['crowd_advisory'],
                    style: HeritageTheme.bodySmall.copyWith(
                      color: HeritageTheme.neutral2,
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
