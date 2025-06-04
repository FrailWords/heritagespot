import 'package:flutter/material.dart';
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
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Icon(
                site.isChurch ? Icons.church : Icons.schedule,
                color: HeritageTheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                _getLocalizedString(context, 'site_timings'),
                style: HeritageTheme.headingSmall.copyWith(
                  color: HeritageTheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Display all relevant timing periods
          for (var period in timingPeriods) ...[
            _buildTimingCard(
              context,
              period,
              site.visitingInfo.timings[period],
            ),
            const SizedBox(height: 12),
          ],

          // Handle daily_masses separately if not already covered
          if (site.visitingInfo.timings.containsKey('daily_masses') &&
              !timingPeriods.contains('daily')) ...[
            _buildDailyMassesCard(context, site),
            const SizedBox(height: 12),
          ],

          // Handle festival_season separately
          if (site.visitingInfo.timings.containsKey('festival_season')) ...[
            _buildFestivalSeasonCard(context, site),
          ],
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
            ? Icons.wb_sunny
            : period == 'evening'
            ? Icons.nightlight_round
            : period == 'sunday'
            ? Icons.calendar_today
            : period == 'weekdays'
            ? Icons.view_week
            : Icons.access_time;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HeritageTheme.primaryLight.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: HeritageTheme.primaryLight.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: HeritageTheme.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                '${_getLocalizedString(context, period.toLowerCase())}: $openTime - $closeTime',
                style: HeritageTheme.labelMedium.copyWith(
                  color: HeritageTheme.primary,
                ),
              ),
            ],
          ),
          if (allServices.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              site.isChurch
                  ? _getLocalizedString(context, 'services')
                  : _getLocalizedString(context, 'special_rituals'),
              style: HeritageTheme.labelSmall.copyWith(
                color: HeritageTheme.neutral1,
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
                            _getLocalizedString(context, 'mass').toLowerCase(),
                          )
                          ? Icons.church
                          : service.toLowerCase().contains(
                            _getLocalizedString(
                              context,
                              'novena',
                            ).toLowerCase(),
                          )
                          ? Icons.bookmark
                          : Icons.auto_awesome,
                      size: 14,
                      color: HeritageTheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        service,
                        style: HeritageTheme.bodySmall.copyWith(
                          color: HeritageTheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDailyMassesCard(BuildContext context, HeritageSite site) {
    final masses = site.visitingInfo.timings['daily_masses'];
    if (masses == null || !(masses is List) || masses.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HeritageTheme.secondary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: HeritageTheme.secondary.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.church, color: HeritageTheme.secondary, size: 20),
              const SizedBox(width: 8),
              Text(
                _getLocalizedString(context, 'daily_masses'),
                style: HeritageTheme.labelMedium.copyWith(
                  color: HeritageTheme.secondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...List<String>.from(masses).map(
            (mass) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Icon(
                    Icons.access_time,
                    size: 14,
                    color: HeritageTheme.secondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      mass,
                      style: HeritageTheme.bodySmall.copyWith(
                        color: HeritageTheme.secondary,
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

  Widget _buildFestivalSeasonCard(BuildContext context, HeritageSite site) {
    final festivalSeason = site.visitingInfo.timings['festival_season'];
    if (festivalSeason == null || !(festivalSeason is Map)) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HeritageTheme.tertiary.withOpacity(0.1),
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
              Icon(Icons.celebration, color: HeritageTheme.secondary, size: 20),
              const SizedBox(width: 8),
              Text(
                _getLocalizedString(context, 'festival_season'),
                style: HeritageTheme.labelMedium.copyWith(
                  color: HeritageTheme.secondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Festival timing
          if (festivalSeason['timing'] != null) ...[
            Row(
              children: [
                Icon(
                  Icons.date_range,
                  size: 14,
                  color: HeritageTheme.secondary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${_getLocalizedString(context, 'timing')}: ${festivalSeason['timing']}',
                    style: HeritageTheme.bodySmall.copyWith(
                      color: HeritageTheme.secondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
          ],

          // Festival services
          if (festivalSeason['services'] != null) ...[
            Row(
              children: [
                Icon(Icons.event, size: 14, color: HeritageTheme.secondary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${_getLocalizedString(context, 'services')}: ${festivalSeason['services']}',
                    style: HeritageTheme.bodySmall.copyWith(
                      color: HeritageTheme.secondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
          ],

          // Crowd advisory
          if (festivalSeason['crowd_advisory'] != null) ...[
            Row(
              children: [
                Icon(Icons.groups, size: 14, color: HeritageTheme.secondary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    festivalSeason['crowd_advisory'],
                    style: HeritageTheme.bodySmall.copyWith(
                      color: HeritageTheme.secondary,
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
