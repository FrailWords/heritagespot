import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/heritage_site.dart';
import '../../providers/language_provider.dart';
import '../../theme/heritage_theme.dart';
import '../../utils/strings.dart';

class FAQSection extends StatefulWidget {
  final HeritageSite site;

  const FAQSection({Key? key, required this.site}) : super(key: key);

  @override
  State<FAQSection> createState() => _FAQSectionState();
}

class _FAQSectionState extends State<FAQSection> {
  Set<int> expandedQuestions = {};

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
    if (widget.site.commonQueries.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children:
            widget.site.commonQueries
                .asMap()
                .entries
                .map((entry) => _buildFAQCard(context, entry.key, entry.value))
                .toList(),
      ),
    );
  }

  Widget _buildFAQCard(BuildContext context, int index, query) {
    final isExpanded = expandedQuestions.contains(index);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: HeritageTheme.info),
      ),
      child: Column(
        children: [
          // Blue Header with Question (expandable)
          InkWell(
            onTap: () {
              setState(() {
                if (isExpanded) {
                  expandedQuestions.remove(index);
                } else {
                  expandedQuestions.add(index);
                }
              });
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: HeritageTheme.primaryLight,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(11),
                  topRight: const Radius.circular(11),
                  bottomLeft:
                      isExpanded ? Radius.zero : const Radius.circular(11),
                  bottomRight:
                      isExpanded ? Radius.zero : const Radius.circular(11),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          query.question,
                          style: HeritageTheme.labelMedium.copyWith(
                            color: HeritageTheme.accent4,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: HeritageTheme.accent4),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _getLocalizedString(
                              context,
                              query.category.toLowerCase(),
                            ),
                            style: HeritageTheme.labelSmall.copyWith(
                              color: HeritageTheme.accent4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          ),

          // White Answer Area (expandable)
          if (isExpanded)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(11),
                  bottomRight: Radius.circular(11),
                ),
              ),
              child: _buildFormattedAnswer(context, query.answer),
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
}
