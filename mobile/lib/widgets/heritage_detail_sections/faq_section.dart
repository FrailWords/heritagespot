import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/heritage_site.dart';
import '../../providers/language_provider.dart';
import '../../theme/heritage_theme.dart';
import '../../utils/strings.dart';

class FAQSection extends StatelessWidget {
  final HeritageSite site;

  const FAQSection({Key? key, required this.site}) : super(key: key);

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
    if (site.commonQueries.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...site.commonQueries.map(
            (query) => Container(
              margin: const EdgeInsets.only(bottom: 12),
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
              child: Theme(
                data: Theme.of(
                  context,
                ).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  title: Text(
                    query.question,
                    style: HeritageTheme.labelMedium.copyWith(
                      color: HeritageTheme.secondary,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: _getCategoryColor(query.category),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _getLocalizedString(
                          context,
                          query.category.toLowerCase(),
                        ),
                        style: HeritageTheme.labelSmall.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  childrenPadding: const EdgeInsets.only(
                    left: 16,
                    right: 16,
                    bottom: 16,
                  ),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                      child: _buildFormattedAnswer(context, query.answer),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Helper method to format the answer with proper paragraphs
  Widget _buildFormattedAnswer(BuildContext context, String answer) {
    // Split the text into paragraphs based on sentences
    List<String> paragraphs = [];

    // First try to split by double spaces or multiple periods
    if (answer.contains('  ') || answer.contains('..')) {
      paragraphs = answer.split(RegExp(r'(\s{2,}|\.\.)'));
    } else {
      // If there are no clear paragraph breaks, create them every 2-3 sentences
      List<String> sentences = answer.split(RegExp(r'(?<=[.!?])\s+'));

      for (int i = 0; i < sentences.length; i += 3) {
        int end = i + 3;
        if (end > sentences.length) end = sentences.length;
        paragraphs.add(sentences.sublist(i, end).join(' '));
      }
    }

    // Filter out empty paragraphs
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
                    style: HeritageTheme.bodyMedium.copyWith(
                      height: 1.5,
                      color: HeritageTheme.textMedium,
                    ),
                  ),
                ),
              )
              .toList(),
    );
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'architecture':
        return HeritageTheme.primaryLight;
      case 'religious':
        return HeritageTheme.primary;
      case 'history':
        return HeritageTheme.secondary;
      case 'customs':
        return HeritageTheme.secondary;
      case 'rituals':
        return HeritageTheme.primary;
      default:
        return HeritageTheme.neutral2;
    }
  }
}
