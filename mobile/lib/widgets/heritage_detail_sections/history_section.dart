import 'package:flutter/material.dart' hide KeyEvent;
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
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Origin section
          Text(
            site.history.origin,
            style: HeritageTheme.bodyLarge.copyWith(
              height: 1.5,
              color: HeritageTheme.neutral2,
            ),
          ),

          const SizedBox(height: 24),

          // Key events header
          Row(
            children: [
              Icon(Icons.timeline, color: HeritageTheme.info),
              const SizedBox(width: 8),
              Text(
                _getLocalizedString(context, 'key_events'),
                style: HeritageTheme.headingSmall.copyWith(
                  color: HeritageTheme.info,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Key events list
          ...site.history.keyEvents.map(
            (event) => _buildEventCard(context, event),
          ),

          const SizedBox(height: 24),

          // Mythology/Legends section
          if (site.history.mythology.isNotEmpty)
            _buildMythologySection(context),
        ],
      ),
    );
  }

  Widget _buildEventCard(BuildContext context, HistoricalKeyEvent event) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Event icon
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              border: Border.all(color: HeritageTheme.info, width: 2),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.history, color: HeritageTheme.info, size: 20),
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
                    color: HeritageTheme.info,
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

  Widget _buildMythologySection(BuildContext context) {
    // Use appropriate title based on site type
    final mythologyTitle = site.isTemple ? 'mythology' : 'legends_and_stories';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.auto_stories, color: HeritageTheme.info),
            const SizedBox(width: 8),
            Text(
              _getLocalizedString(context, mythologyTitle),
              style: HeritageTheme.headingSmall.copyWith(
                color: HeritageTheme.info,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        Column(
          children:
              site.history.mythology
                  .map(
                    (myth) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Icon(
                              Icons.auto_stories,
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
                    ),
                  )
                  .toList(),
        ),
      ],
    );
  }
}
