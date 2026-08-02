import 'package:flutter/cupertino.dart';

import '../providers/language_provider.dart';
import '../utils/strings.dart';

/// Model representing a state within a region
class IndianState {
  final String id;
  final String name;
  final List<String> siteIds;
  final Map<String, String> siteTypes = {}; // Maps siteId to its type_group

  IndianState({required this.id, required this.name, required this.siteIds});

  void addSiteId(String siteId) {
    if (!siteIds.contains(siteId)) {
      siteIds.add(siteId);
    }
  }

  void addSiteWithType(String siteId, String type) {
    addSiteId(siteId);
    siteTypes[siteId] = type;
  }

  // Helper to get all sites of a specific type
  List<String> getSitesByType(String type) {
    return siteIds.where((id) => siteTypes[id] == type).toList();
  }

  String getLocalizedName(
    BuildContext context,
    LanguageProvider languageProvider,
  ) {
    final languageCode = languageProvider.currentLanguage?.code ?? 'eng_Latn';

    // Use state_id as the translation key
    final translationKey = 'state_${id.toLowerCase()}';

    // Check if a translation exists, otherwise return the default name
    final localizedName = AppStrings.get(translationKey, languageCode);

    // If the key is returned (meaning no translation found), return the default name
    return (localizedName == translationKey) ? name : localizedName;
  }
}
