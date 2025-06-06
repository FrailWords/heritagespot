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
                      color: HeritageTheme.info,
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
                        border: Border.all(
                          color: _getCategoryColor(query.category),
                          width: 1,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _getLocalizedString(
                          context,
                          query.category.toLowerCase(),
                        ),
                        style: HeritageTheme.labelSmall.copyWith(
                          color: _getCategoryColor(query.category),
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
                  children: [_buildFormattedAnswer(context, query.answer)],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormattedAnswer(BuildContext context, String answer) {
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
                    style: HeritageTheme.bodyMedium.copyWith(
                      height: 1.5,
                      color: HeritageTheme.neutral2,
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
        return HeritageTheme.info;
      case 'religious':
        return HeritageTheme.info;
      case 'history':
        return HeritageTheme.info;
      case 'customs':
        return HeritageTheme.info;
      case 'rituals':
        return HeritageTheme.info;
      default:
        return HeritageTheme.info;
    }
  }
}
