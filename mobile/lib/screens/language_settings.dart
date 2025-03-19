import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/language.dart';
import '../providers/language_provider.dart';

class LanguageSettingsScreen extends StatelessWidget {
  const LanguageSettingsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Language Settings'), elevation: 0),
      body: Column(
        children: [
          // Header with informational text
          Container(
            padding: const EdgeInsets.all(16),
            color: Theme.of(context).primaryColor.withOpacity(0.1),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Theme.of(context).primaryColor),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    'Select your preferred language. The app will display heritage site information in this language when available.',
                    style: TextStyle(
                      color: Theme.of(context).primaryColor.withOpacity(0.8),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Loading indicator if languages are being loaded
          if (languageProvider.isLoading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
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
                      style: TextStyle(
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    subtitle: Text(language.nativeName),
                    leading: _buildLanguageIcon(language),
                    trailing:
                        isSelected
                            ? Icon(
                              Icons.check_circle,
                              color: Theme.of(context).primaryColor,
                            )
                            : null,
                    selected: isSelected,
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
            child: Card(
              elevation: 0,
              color: Colors.amber.withOpacity(0.1),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Note:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.amber[800],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Some heritage sites may not have information in all languages. English will be used as a fallback when translations are not available.',
                      style: TextStyle(color: Colors.amber[800]),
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

  Widget _buildLanguageIcon(Language language) {
    // For simplicity, using first 2 letters of language name as icon
    // In a real app, you would use proper language icons/flags

    Color backgroundColor;
    switch (language.code) {
      case Language.english:
        backgroundColor = Colors.red;
        break;
      case Language.hindi:
        backgroundColor = Colors.orange;
        break;
      case Language.tamil:
        backgroundColor = Colors.amber;
        break;
      case Language.telugu:
        backgroundColor = Colors.green;
        break;
      case Language.kannada:
        backgroundColor = Colors.blue;
        break;
      case Language.malayalam:
        backgroundColor = Colors.indigo;
        break;
      case Language.urdu:
        backgroundColor = Colors.purple;
        break;
      default:
        backgroundColor = Colors.grey;
    }

    return CircleAvatar(
      backgroundColor: backgroundColor,
      child: Text(
        language.name.substring(0, 2).toUpperCase(),
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
