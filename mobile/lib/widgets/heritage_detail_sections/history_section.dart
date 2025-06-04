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
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: HeritageTheme.tertiaryLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: HeritageTheme.tertiary.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Text(
              site.history.origin,
              style: HeritageTheme.bodyLarge.copyWith(
                height: 1.5,
                color: HeritageTheme.textDark,
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Key events header
          Row(
            children: [
              Icon(Icons.timeline, color: HeritageTheme.primary),
              const SizedBox(width: 8),
              Text(
                _getLocalizedString(context, 'key_events'),
                style: HeritageTheme.headingSmall.copyWith(
                  color: HeritageTheme.primary,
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Event icon
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: HeritageTheme.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.history, color: HeritageTheme.primary, size: 20),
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
                    color: HeritageTheme.secondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  event.date,
                  style: HeritageTheme.bodySmall.copyWith(
                    color: HeritageTheme.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  event.significance,
                  style: HeritageTheme.bodyMedium.copyWith(
                    color: HeritageTheme.textMedium,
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
            Icon(Icons.auto_stories, color: HeritageTheme.secondary),
            const SizedBox(width: 8),
            Text(
              _getLocalizedString(context, mythologyTitle),
              style: HeritageTheme.headingSmall.copyWith(
                color: HeritageTheme.secondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: HeritageTheme.secondary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: HeritageTheme.secondary.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Column(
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
                                color: HeritageTheme.secondary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                myth,
                                style: HeritageTheme.bodyMedium.copyWith(
                                  color: HeritageTheme.textDark,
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
        ),
      ],
    );
  }
}
