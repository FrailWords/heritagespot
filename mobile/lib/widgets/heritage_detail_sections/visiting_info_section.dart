import 'package:flutter/material.dart';
import 'package:heritage_spot/widgets/heritage_detail_sections/section_card.dart';
import 'package:provider/provider.dart';

import '../../models/heritage_site.dart';
import '../../providers/language_provider.dart';
import '../../theme/heritage_theme.dart';
import '../../utils/strings.dart';

class VisitingInfoSection extends StatelessWidget {
  final HeritageSite site;

  const VisitingInfoSection({Key? key, required this.site}) : super(key: key);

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
          // Dress Code Section (based on screenshot)
          SectionCard(
            title: _getLocalizedString(context, 'dress_code'),
            icon: Icons.checkroom_outlined,
            child: _buildDressCodeContent(context),
          ),

          const SizedBox(height: 16),

          // Guidelines Section
          SectionCard(
            title: _getLocalizedString(context, 'guidelines'),
            icon: Icons.info_outlined,
            child: _buildGuidelinesContent(context),
          ),

          const SizedBox(height: 16),

          // Accessibility Section (based on screenshot)
          SectionCard(
            title: _getLocalizedString(context, 'accessibility'),
            icon: Icons.accessible_outlined,
            child: _buildAccessibilityContent(context),
          ),
        ],
      ),
    );
  }

  Widget _buildDressCodeContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children:
          site.visitingInfo.dressCode.entries
              .map(
                (entry) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Category tag (Men/Women)
                    Container(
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
                        _getLocalizedString(context, entry.key.toLowerCase()),
                        style: HeritageTheme.labelSmall.copyWith(
                          color: HeritageTheme.primaryLight,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Rules with checkmarks
                    ...entry.value.map(
                      (rule) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.check_circle_outlined,
                              size: 16,
                              color: HeritageTheme.info,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                rule,
                                style: HeritageTheme.bodyMedium.copyWith(
                                  height: 1.3,
                                  color: HeritageTheme.neutral2,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              )
              .toList(),
    );
  }

  Widget _buildGuidelinesContent(BuildContext context) {
    return Column(
      children:
          site.visitingInfo.guidelines
              .map(
                (guideline) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Icon(
                          Icons.warning_amber,
                          size: 16,
                          color: HeritageTheme.error,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          guideline,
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

  Widget _buildAccessibilityContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children:
          site.visitingInfo.accessibility.entries
              .map(
                (entry) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Category tag (Senior Citizens, Disabled Access, etc.)
                    Container(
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
                            _getAccessibilityIcon(entry.key),
                            size: 16,
                            color: HeritageTheme.primaryLight,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _getLocalizedString(
                              context,
                              entry.key.toLowerCase(),
                            ),
                            style: HeritageTheme.labelSmall.copyWith(
                              color: HeritageTheme.primaryLight,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Accessibility features with checkmarks
                    ...entry.value.map(
                      (info) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.check_circle_outlined,
                              size: 16,
                              color: HeritageTheme.info,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                info,
                                style: HeritageTheme.bodyMedium.copyWith(
                                  color: HeritageTheme.neutral2,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              )
              .toList(),
    );
  }

  IconData _getAccessibilityIcon(String key) {
    switch (key) {
      case 'senior_citizens':
        return Icons.elderly_outlined;
      case 'disabled_access':
        return Icons.accessible_outlined;
      case 'medical_facilities':
        return Icons.medical_services_outlined;
      default:
        return Icons.info;
    }
  }
}
