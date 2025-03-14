import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/language.dart';
import '../providers/language_provider.dart';
import '../utils/strings.dart';

class LanguageSelector extends StatelessWidget {
  final bool showNativeNames;
  final BoxDecoration? decoration;
  final bool compact;

  const LanguageSelector({
    Key? key,
    this.showNativeNames = true,
    this.decoration,
    this.compact = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);

    if (languageProvider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final currentLanguage = languageProvider.currentLanguage;
    if (currentLanguage == null) {
      return const SizedBox.shrink();
    }

    if (compact) {
      return _buildCompactSelector(context, languageProvider, currentLanguage);
    } else {
      return _buildFullSelector(context, languageProvider, currentLanguage);
    }
  }

  Widget _buildCompactSelector(
    BuildContext context,
    LanguageProvider languageProvider,
    Language currentLanguage,
  ) {
    return InkWell(
      onTap: () => _showLanguageSelectionDialog(context, languageProvider),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration:
            decoration ??
            BoxDecoration(
              color: Theme.of(context).primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Language indicator using native script
            _getLanguageIndicator(currentLanguage.code, context),
            const SizedBox(width: 8),
            Text(
              showNativeNames
                  ? currentLanguage.nativeName
                  : currentLanguage.name,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).primaryColor,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.arrow_drop_down,
              color: Theme.of(context).primaryColor,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFullSelector(
    BuildContext context,
    LanguageProvider languageProvider,
    Language currentLanguage,
  ) {
    final selectLanguageText = AppStrings.get(
      'select_language',
      currentLanguage.code,
    );
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              selectLanguageText,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  languageProvider.availableLanguages.map((language) {
                    final isSelected = language.code == currentLanguage.code;
                    return InkWell(
                      onTap: () {
                        languageProvider.setLanguage(language.code);
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color:
                              isSelected
                                  ? Theme.of(context).primaryColor
                                  : Theme.of(
                                    context,
                                  ).primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Language indicator using native script
                            _getLanguageIndicator(
                              language.code,
                              context,
                              isSelected: isSelected,
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  language.name,
                                  style: TextStyle(
                                    color:
                                        isSelected
                                            ? Colors.white
                                            : Colors.black87,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (showNativeNames &&
                                    language.nativeName != language.name)
                                  Text(
                                    language.nativeName,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color:
                                          isSelected
                                              ? Colors.white.withOpacity(0.8)
                                              : Colors.black54,
                                    ),
                                  ),
                              ],
                            ),
                            if (isSelected) ...[
                              const SizedBox(width: 8),
                              Icon(
                                Icons.check_circle,
                                color: Colors.white,
                                size: 16,
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  // Create a text-based language indicator widget using native script characters
  Widget _getLanguageIndicator(
    String languageCode,
    BuildContext context, {
    bool isSelected = false,
  }) {
    // Get a character from the native script
    final nativeChar = Language.getNativeChar(languageCode);

    // Choose appropriate colors based on selection state
    final backgroundColor =
        isSelected
            ? Colors.white.withOpacity(0.3)
            : _getLanguageColor(languageCode);

    final textColor = isSelected ? Colors.white : Colors.white;

    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: backgroundColor),
      child: Text(
        nativeChar,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: textColor,
        ),
      ),
    );
  }

  // Get a consistent color for each language
  Color _getLanguageColor(String languageCode) {
    // Extract script-independent language code for consistent coloring
    final baseCode = languageCode.split('_')[0];

    // Generate a consistent color based on the language code
    // This ensures each language family has the same color regardless of script
    switch (baseCode) {
      case 'eng':
        return Colors.blue;
      case 'hin':
        return Colors.orange;
      case 'tam':
        return Colors.red;
      case 'tel':
        return Colors.purple;
      case 'kan':
        return Colors.green;
      case 'mal':
        return Colors.teal;
      case 'mar':
        return Colors.deepOrange;
      case 'ben':
        return Colors.indigo;
      case 'guj':
        return Colors.amber;
      default:
        // For other languages, create a color based on the hashcode of the language code
        final hash = languageCode.hashCode;
        return Color((hash & 0xFFFFFF) | 0xFF000000);
    }
  }

  Future<void> _showLanguageSelectionDialog(
    BuildContext context,
    LanguageProvider languageProvider,
  ) async {
    final currentLanguage = languageProvider.currentLanguage;
    if (currentLanguage == null) return;

    return showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(
              AppStrings.get('select_language', currentLanguage.code),
            ),
            content: Container(
              width: double.maxFinite,
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: languageProvider.availableLanguages.length,
                itemBuilder: (context, index) {
                  final language = languageProvider.availableLanguages[index];
                  final isSelected =
                      language.code == languageProvider.currentLanguage?.code;

                  return ListTile(
                    leading: _getLanguageIndicator(language.code, context),
                    title: Text(language.name),
                    subtitle: Text(language.nativeName),
                    trailing:
                        isSelected
                            ? Icon(
                              Icons.check,
                              color: Theme.of(context).primaryColor,
                            )
                            : null,
                    selected: isSelected,
                    onTap: () {
                      languageProvider.setLanguage(language.code);
                      Navigator.of(context).pop();
                    },
                  );
                },
              ),
            ),
            actions: [
              TextButton(
                child: Text(AppStrings.get('back', currentLanguage.code)),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
    );
  }
}
