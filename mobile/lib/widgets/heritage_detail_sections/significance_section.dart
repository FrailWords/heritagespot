import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/heritage_site.dart';
import '../../providers/language_provider.dart';
import '../../theme/heritage_theme.dart';
import '../../utils/strings.dart';
import 'content_card.dart';

class SignificanceSection extends StatelessWidget {
  final HeritageSite site;

  const SignificanceSection({Key? key, required this.site}) : super(key: key);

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
    final significanceFields = site.allSignificanceFields;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Each significance type gets its own ContentCard (based on screenshot)
          ...significanceFields.entries
              .where((entry) => entry.value.isNotEmpty)
              .map((entry) => _buildSignificanceCard(context, entry)),

          // Special features section (if any)
          if (site.significance.specialFeatures.isNotEmpty) ...[
            const SizedBox(height: 16),
            ...site.significance.specialFeatures.map(
              (feature) => _buildSpecialFeatureCard(context, feature),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSignificanceCard(
    BuildContext context,
    MapEntry<String, String> entry,
  ) {
    // Get properly capitalized title
    String title = _getLocalizedString(context, entry.key);
    if (title.isNotEmpty) {
      title = title[0].toUpperCase() + title.substring(1);

      // Add "Significance" if not already included
      final significanceWord = _getLocalizedString(context, 'significance');
      if (!title.toLowerCase().contains(significanceWord.toLowerCase())) {
        title = "$title $significanceWord";
      }
    }

    return ContentCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon and title row (like in the screenshot)
          Row(
            children: [
              Icon(
                _getSignificanceIcon(entry.key),
                color: HeritageTheme.primaryLight,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: HeritageTheme.labelMedium.copyWith(
                    color: HeritageTheme.primaryLight,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Content
          _buildFormattedParagraphs(context, entry.value),
        ],
      ),
    );
  }

  Widget _buildSpecialFeatureCard(BuildContext context, String feature) {
    return ContentCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon and title row
          Row(
            children: [
              Icon(
                Icons.star_outlined,
                color: HeritageTheme.primaryLight,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  feature,
                  style: HeritageTheme.labelMedium.copyWith(
                    color: HeritageTheme.primaryLight,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Content
          Text(
            _getLocalizedString(context, 'unique_characteristic'),
            style: HeritageTheme.bodyMedium.copyWith(
              color: HeritageTheme.neutral2,
              height: 1.4,
            ),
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

  // Helper method for significance icons
  IconData _getSignificanceIcon(String key) {
    switch (key.toLowerCase()) {
      case 'religious':
        return Icons.temple_buddhist_outlined;
      case 'architectural':
        return Icons.architecture_outlined;
      case 'cultural':
        return Icons.diversity_3_outlined;
      case 'historical':
        return Icons.history_edu_outlined;
      case 'archaeological':
        return Icons.landscape_outlined;
      case 'educational':
        return Icons.school_outlined;
      default:
        return Icons.star_outlined;
    }
  }
}
