import 'package:flutter/cupertino.dart';

import '../providers/language_provider.dart';
import '../utils/strings.dart';

/// Model representing a state within a region
class IndianState {
  final String id;
  final String name;
  final List<String> templeIds;

  IndianState({
    required this.id,
    required this.name,
    required this.templeIds,
  });

  /// Add a temple ID to the state
  void addTempleId(String templeId) {
    if (!templeIds.contains(templeId)) {
      templeIds.add(templeId);
    }
  }

  String getLocalizedName(BuildContext context, LanguageProvider languageProvider) {
    final languageCode = languageProvider.currentLanguage?.code ?? 'eng_Latn';

    // Use state_id as the translation key
    final translationKey = 'state_${id.toLowerCase()}';

    // Check if a translation exists, otherwise return the default name
    final localizedName = AppStrings.get(translationKey, languageCode);

    // If the key is returned (meaning no translation found), return the default name
    return (localizedName == translationKey) ? name : localizedName;
  }

}