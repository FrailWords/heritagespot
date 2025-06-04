import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/language.dart';
import '../providers/language_provider.dart';
import '../theme/heritage_theme.dart';

class LanguageSettingsScreen extends StatelessWidget {
  const LanguageSettingsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          'Language Settings',
          style: HeritageTheme.headingMedium.copyWith(
            color: HeritageTheme.secondary, // Brown title
          ),
        ),
        elevation: 0,
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: HeritageTheme.neutral1),
      ),
      body: Column(
        children: [
          // Header with informational text
          Container(
            padding: const EdgeInsets.all(16),
            color: HeritageTheme.tertiaryLight, // Light cream background
            child: Row(
              children: [
                Icon(Icons.info_outline, color: HeritageTheme.primary),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    'Select your preferred language. The app will display heritage site information in this language when available.',
                    style: HeritageTheme.bodyMedium.copyWith(
                      color: HeritageTheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Loading indicator if languages are being loaded
          if (languageProvider.isLoading)
            const Expanded(
              child: Center(
                child: CircularProgressIndicator(color: HeritageTheme.primary),
              ),
            )
          else
            Expanded(
              child: ListView.builder(
                itemCount: languageProvider.availableLanguages.length,
                itemBuilder: (context, index) {
                  final language = languageProvider.availableLanguages[index];
                  final isSelected =
                      language.code == languageProvider.currentLanguage?.code;

                  return ListTile(
                    title: Text(
                      language.name,
                      style:
                          isSelected
                              ? HeritageTheme.labelMedium.copyWith(
                                color:
                                    HeritageTheme
                                        .secondary, // Brown when selected
                              )
                              : HeritageTheme.bodyMedium,
                    ),
                    subtitle: Text(
                      language.nativeName,
                      style: HeritageTheme.bodySmall.copyWith(
                        color: HeritageTheme.neutral2,
                      ),
                    ),
                    leading: _buildLanguageIcon(language, isSelected),
                    trailing:
                        isSelected
                            ? Icon(
                              Icons.check_circle,
                              color: HeritageTheme.success, // Green checkmark
                            )
                            : null,
                    selected: isSelected,
                    selectedTileColor:
                        HeritageTheme.tertiaryLight, // Light cream selection
                    onTap: () {
                      languageProvider.setLanguage(language.code);
                    },
                  );
                },
              ),
            ),

          // Information about available translations
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: HeritageTheme.tertiaryLight, // Light cream background
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: HeritageTheme.tertiary.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Note:',
                    style: HeritageTheme.labelMedium.copyWith(
                      color: HeritageTheme.secondary, // Brown header
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Some heritage sites may not have information in all languages. English will be used as a fallback when translations are not available.',
                    style: HeritageTheme.bodyMedium.copyWith(
                      color:
                          HeritageTheme
                              .neutral2, // Dark text on light background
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

  Widget _buildLanguageIcon(Language language, bool isSelected) {
    return CircleAvatar(
      backgroundColor:
          isSelected
              ? HeritageTheme
                  .secondary // Brown when selected
              : HeritageTheme.neutral2, // Gray when not selected
      child: Text(
        language.name.substring(0, 2).toUpperCase(),
        style: HeritageTheme.labelSmall.copyWith(
          color: Colors.white, // White text on colored background
        ),
      ),
    );
  }
}
