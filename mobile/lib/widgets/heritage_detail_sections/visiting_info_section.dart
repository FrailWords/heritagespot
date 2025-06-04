import 'package:flutter/material.dart';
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
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildDressCode(context),
          const SizedBox(height: 16),
          _buildGuidelines(context),
          const SizedBox(height: 16),
          _buildAccessibility(context),
        ],
      ),
    );
  }

  Widget _buildDressCode(BuildContext context) {
    return Container(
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
          Row(
            children: [
              Icon(Icons.checkroom, color: HeritageTheme.primary),
              const SizedBox(width: 8),
              Text(
                _getLocalizedString(context, 'dress_code'),
                style: HeritageTheme.headingSmall.copyWith(
                  color: HeritageTheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...site.visitingInfo.dressCode.entries.map(
            (entry) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: HeritageTheme.tertiaryMedium,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: HeritageTheme.tertiary.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    _getLocalizedString(context, entry.key.toLowerCase()),
                    style: HeritageTheme.labelSmall.copyWith(
                      color: HeritageTheme.neutral1,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ...entry.value.map(
                  (rule) => Padding(
                    padding: const EdgeInsets.only(left: 8, bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.check_circle,
                          size: 16,
                          color: HeritageTheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            rule,
                            style: HeritageTheme.bodyMedium.copyWith(
                              height: 1.3,
                              color: HeritageTheme.textMedium,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGuidelines(BuildContext context) {
    return Container(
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
          Row(
            children: [
              Icon(Icons.info, color: HeritageTheme.secondary),
              const SizedBox(width: 8),
              Text(
                _getLocalizedString(context, 'guidelines'),
                style: HeritageTheme.headingSmall.copyWith(
                  color: HeritageTheme.secondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: HeritageTheme.secondary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: HeritageTheme.secondary.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Column(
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
                                  size: 14,
                                  color: HeritageTheme.secondary,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  guideline,
                                  style: HeritageTheme.bodyMedium.copyWith(
                                    color: HeritageTheme.secondary,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccessibility(BuildContext context) {
    return Container(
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
          Row(
            children: [
              Icon(Icons.accessible, color: HeritageTheme.primary),
              const SizedBox(width: 8),
              Text(
                _getLocalizedString(context, 'accessibility'),
                style: HeritageTheme.headingSmall.copyWith(
                  color: HeritageTheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...site.visitingInfo.accessibility.entries.map(
            (entry) => Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: HeritageTheme.primaryLight.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: HeritageTheme.primaryLight.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 2,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _getAccessibilityIcon(entry.key),
                          size: 16,
                          color: HeritageTheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _getLocalizedString(context, entry.key.toLowerCase()),
                          style: HeritageTheme.labelSmall.copyWith(
                            color: HeritageTheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...entry.value.map(
                    (info) => Padding(
                      padding: const EdgeInsets.only(left: 8, bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Icon(
                              Icons.check_circle,
                              size: 14,
                              color: HeritageTheme.primary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              info,
                              style: HeritageTheme.bodyMedium.copyWith(
                                color: HeritageTheme.textMedium,
                                height: 1.3,
                              ),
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

  IconData _getAccessibilityIcon(String key) {
    switch (key) {
      case 'senior_citizens':
        return Icons.elderly;
      case 'disabled_access':
        return Icons.accessible;
      case 'medical_facilities':
        return Icons.medical_services;
      default:
        return Icons.info;
    }
  }
}
