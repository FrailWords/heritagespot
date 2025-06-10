import 'package:flutter/material.dart' hide KeyEvent;
import 'package:heritage_spot/widgets/heritage_detail_sections/section_card.dart';
import 'package:provider/provider.dart';

import '../../models/heritage_site.dart';
import '../../providers/language_provider.dart';
import '../../theme/heritage_theme.dart';
import '../../utils/strings.dart';

class HistorySection extends StatelessWidget {
  final HeritageSite site;

  const HistorySection({Key? key, required this.site}) : super(key: key);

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
          _buildFormattedParagraphs(context, site.history.origin),
          const SizedBox(height: 24),

          // Key events as a SectionCard (based on screenshot showing timeline)
          if (site.history.keyEvents.isNotEmpty)
            SectionCard(
              title: _getLocalizedString(context, 'key_events'),
              icon: Icons.timeline_outlined,
              child: Column(
                children:
                    site.history.keyEvents
                        .map((event) => _buildEventItem(context, event))
                        .toList(),
              ),
            ),

          const SizedBox(height: 16),

          // Mythology/Legends section (based on screenshot)
          if (site.history.mythology.isNotEmpty)
            SectionCard(
              title: _getLocalizedString(
                context,
                site.isTemple ? 'mythology' : 'legends_and_stories',
              ),
              icon: Icons.auto_stories_outlined,
              child: Column(
                children:
                    site.history.mythology
                        .map((myth) => _buildMythologyItem(context, myth))
                        .toList(),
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

  Widget _buildEventItem(BuildContext context, HistoricalKeyEvent event) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Event icon
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              border: Border.all(color: HeritageTheme.primaryLight, width: 2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.history_outlined,
              color: HeritageTheme.info,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),

          // Event details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.event,
                  style: HeritageTheme.labelMedium.copyWith(
                    color: HeritageTheme.primaryLight,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  event.date,
                  style: HeritageTheme.bodySmall.copyWith(
                    color: HeritageTheme.neutral2,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  event.significance,
                  style: HeritageTheme.bodyMedium.copyWith(
                    color: HeritageTheme.neutral2,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMythologyItem(BuildContext context, String myth) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Icon(
              Icons.auto_stories_outlined,
              size: 18,
              color: HeritageTheme.info,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              myth,
              style: HeritageTheme.bodyMedium.copyWith(
                color: HeritageTheme.neutral2,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
