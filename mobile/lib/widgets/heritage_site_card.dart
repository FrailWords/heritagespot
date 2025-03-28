import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../models/heritage_site.dart';
import '../providers/language_provider.dart';
import '../theme/heritage_theme.dart';
import '../utils/strings.dart';
import '../widgets/cached_image_widget.dart';

class HeritageSiteCard extends StatelessWidget {
  final HeritageSite site;
  final Position? userLocation;
  final bool showDistance;

  const HeritageSiteCard({
    Key? key,
    required this.site,
    this.userLocation,
    this.showDistance = false,
  }) : super(key: key);

  String _formatDistance() {
    if (userLocation == null) return '';

    final distance = Geolocator.distanceBetween(
      userLocation!.latitude,
      userLocation!.longitude,
      site.location.latitude,
      site.location.longitude,
    );

    if (distance < 1000) {
      return '${distance.toStringAsFixed(0)}m';
    }
    return '${(distance / 1000).toStringAsFixed(1)}km';
  }

  @override
  Widget build(BuildContext context) {
    // Get current language
    final languageProvider = Provider.of<LanguageProvider>(context);
    final languageCode = languageProvider.currentLanguage?.code ?? 'eng_Latn';

    // Get site-specific color and icon
    final siteColor = HeritageTheme.getSiteColor(site.type);
    final siteIcon = HeritageTheme.getSiteIcon(site.type);

    return Card(
      elevation: 4,
      shadowColor: Colors.black26,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image and badges
            Stack(
              children: [
                // Image
                Hero(
                  tag: 'site_image_${site.id}',
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(16),
                    ),
                    child: CachedImageWidget(
                      siteId: site.id,
                      imageName: 'main.jpg',
                      height: 200,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),

                // Gradient overlay for better text visibility at the bottom
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  height: 60,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.black.withOpacity(0.7),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),

                // Distance badge
                if (showDistance && userLocation != null)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.near_me,
                            size: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _formatDistance(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Site type badge
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: siteColor.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(siteIcon, size: 14, color: Colors.white),
                        const SizedBox(width: 4),
                        Text(
                          AppStrings.get(site.type, languageCode).toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Language Badge
                Positioned(
                  bottom: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color:
                          HeritageTheme.languageColors[languageCode]
                              ?.withOpacity(0.9) ??
                          HeritageTheme.languageColors['eng_Latn']!.withOpacity(
                            0.9,
                          ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 2,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Text(
                      languageProvider.currentLanguage?.nativeName ?? 'English',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Content
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Site Name
                  Text(
                    site.name,
                    style: HeritageTheme.headingSmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),

                  // Brief Description
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        site.brief,
                        style: HeritageTheme.bodyMedium.copyWith(
                          color: HeritageTheme.textMedium,
                          height: 1.5,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Location
                  Row(
                    children: [
                      Icon(
                        Icons.location_on,
                        size: 16,
                        color: HeritageTheme.textLight,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          site.location.address,
                          style: HeritageTheme.bodySmall.copyWith(
                            color: HeritageTheme.textMedium,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Info Pills
                  SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        // Opening time pill
                        if (site.visitingInfo.timings.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: _buildInfoPill(
                              context,
                              '${AppStrings.get('opens', languageCode)} ${site.visitingInfo.getFormattedOpeningTime()}',
                              HeritageTheme.warning,
                              Icons.access_time,
                            ),
                          ),

                        // Dress code pill
                        if (site.visitingInfo.dressCode.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: _buildInfoPill(
                              context,
                              AppStrings.get('dress_code', languageCode),
                              HeritageTheme.info,
                              Icons.checkroom,
                            ),
                          ),

                        // Special features pills
                        ...site.significance.specialFeatures
                            .take(2)
                            .map(
                              (feature) => Padding(
                                padding: const EdgeInsets.only(right: 8.0),
                                child: _buildInfoPill(
                                  context,
                                  feature,
                                  siteColor,
                                  Icons.star,
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getSignificanceTypeLabel(HeritageSite site, BuildContext context) {
    // Find which type of significance is shown as brief
    for (var entry in site.allSignificanceFields.entries) {
      if (entry.value == site.brief) {
        // Use the languageProvider to get localized string
        final languageProvider = Provider.of<LanguageProvider>(context);
        final languageCode = languageProvider.currentLanguage?.code ?? 'eng_Latn';

        // Get the significance type and capitalize first letter
        String significanceType = AppStrings.get(entry.key, languageCode);
        if (significanceType.isNotEmpty) {
          significanceType = significanceType[0].toUpperCase() + significanceType.substring(1);
        }

        // Just return the type (without adding "Significance" again)
        return significanceType;
      }
    }
    return '';
  }

  Widget _buildInfoPill(
    BuildContext context,
    String text,
    Color color,
    IconData icon,
  ) {
    return Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.6,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
              softWrap: true,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
