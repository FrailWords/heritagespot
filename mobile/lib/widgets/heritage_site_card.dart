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
  final String? heroTag; // Add this parameter
  final VoidCallback? onTap; // Add this parameter for custom navigation

  const HeritageSiteCard({
    Key? key,
    required this.site,
    this.userLocation,
    this.showDistance = false,
    this.heroTag, // Add this parameter
    this.onTap, // Add this parameter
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

    // Get site-specific icon
    final siteIcon = HeritageTheme.getSiteIcon(site.type);

    // Use provided heroTag or create a unique fallback
    final effectiveHeroTag = heroTag ?? 'site_image_${site.id}_${hashCode}';

    return Container(
      margin: const EdgeInsets.only(bottom: 16), // Remove horizontal margin
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16), // Reduced from 20 to 16
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16), // Match container radius
        onTap: onTap, // Use provided onTap callback
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image and badges
            Stack(
              children: [
                // Image - NOW USING THE CORRECT HERO TAG
                Hero(
                  tag: effectiveHeroTag, // Use the effective hero tag
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(16), // Match container radius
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

                // Site type badge - top left, brown background
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: HeritageTheme.tertiaryMedium, // Brown background
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(siteIcon, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          AppStrings.get(site.type, languageCode),
                          style: HeritageTheme.labelSmall.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Distance badge - top right, darker green background
                if (showDistance && userLocation != null)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: HeritageTheme.primaryLight,
                        borderRadius: BorderRadius.circular(16),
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
                            style: HeritageTheme.labelSmall.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Language badge - bottom right, blue background
                Positioned(
                  bottom: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: HeritageTheme.neutral2,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      languageProvider.currentLanguage?.nativeName ?? 'English',
                      style: HeritageTheme.labelSmall.copyWith(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Content
            Padding(
              padding: const EdgeInsets.all(16), // Reduced from 20 to 16
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Site Name - brown color, proper sizing
                  Text(
                    site.name,
                    style: HeritageTheme.headingSmall.copyWith(
                      color: HeritageTheme.primaryLight,
                      fontSize: 18, // Slightly smaller
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),

                  // Brief Description - gray text
                  Text(
                    site.brief,
                    style: HeritageTheme.bodyMedium.copyWith(
                      color: HeritageTheme.neutral2,
                      height: 1.4,
                      fontSize: 14,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),

                  // Location with icon - lighter gray text
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.location_on,
                        size: 16,
                        color: HeritageTheme.primaryLight,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          site.location.address,
                          style: HeritageTheme.bodySmall.copyWith(
                            color: HeritageTheme.primaryLight,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Info Pills - horizontal scrollable row
                  SingleChildScrollView(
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
                              Icons.access_time_outlined,
                            ),
                          ),

                        // Dress code pill
                        if (site.visitingInfo.dressCode.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: _buildInfoPill(
                              context,
                              AppStrings.get('dress_code', languageCode),
                              Icons.checkroom_outlined,
                            ),
                          ),

                        // Special features pills (max 2)
                        ...site.significance.specialFeatures
                            .take(2)
                            .map(
                              (feature) => Padding(
                                padding: const EdgeInsets.only(right: 8.0),
                                child: _buildInfoPill(
                                  context,
                                  feature,
                                  Icons.star_outline,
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

  Widget _buildInfoPill(BuildContext context, String text, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ), // Smaller padding
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HeritageTheme.secondary, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14, // Smaller icon
            color: HeritageTheme.secondary,
          ),
          const SizedBox(width: 4),
          Text(
            text,
            style: HeritageTheme.labelSmall.copyWith(
              color: HeritageTheme.secondary,
              fontSize: 11, // Smaller text
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
