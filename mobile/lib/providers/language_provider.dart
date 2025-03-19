import 'package:flutter/material.dart';

import '../models/language.dart';
import '../services/heritage_site_service.dart';

class LanguageProvider extends ChangeNotifier {
  final HeritageSiteService heritageSiteDataService = HeritageSiteService();

  Language? _currentLanguage;
  List<Language> _availableLanguages = [];
  bool _isLoading = true;

  // Add a list of listeners that will be notified when language changes
  final List<Function()> _languageChangeListeners = [];

  LanguageProvider() {
    _initLanguages();
  }

  // Initialize available languages
  Future<void> _initLanguages() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Load available languages from database
      _availableLanguages = await heritageSiteDataService.getLanguages();

      // Get the current language code from preferences
      final currentLanguageCode =
          await heritageSiteDataService.getCurrentLanguageCode();

      // Find the current language in available languages
      _currentLanguage = _availableLanguages.firstWhere(
        (lang) => lang.code == currentLanguageCode,
        orElse:
            () => _availableLanguages.firstWhere(
              (lang) => lang.code == HeritageSiteService.DEFAULT_LANGUAGE,
              orElse: () => _availableLanguages.first,
            ),
      );
    } catch (e) {
      print('Error initializing languages: $e');
      // Set default language on error
      if (_availableLanguages.isEmpty) {
        // Create language objects for all supported languages
        _availableLanguages =
            Language.allCodes
                .map(
                  (code) => Language(
                    code: code,
                    name: Language.getName(code),
                    nativeName: Language.getNativeName(code),
                  ),
                )
                .toList();
      }

      _currentLanguage = _availableLanguages.firstWhere(
        (lang) => lang.code == HeritageSiteService.DEFAULT_LANGUAGE,
        orElse: () => _availableLanguages.first,
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Getters
  Language? get currentLanguage => _currentLanguage;

  List<Language> get availableLanguages => _availableLanguages;

  bool get isLoading => _isLoading;

  // Register a listener to be notified when language changes
  void addLanguageChangeListener(Function() listener) {
    if (!_languageChangeListeners.contains(listener)) {
      _languageChangeListeners.add(listener);
    }
  }

  // Remove a language change listener
  void removeLanguageChangeListener(Function() listener) {
    _languageChangeListeners.remove(listener);
  }

  // Notify all registered listeners about language change
  void _notifyLanguageChangeListeners() {
    for (final listener in _languageChangeListeners) {
      listener();
    }
  }

  // Change current language
  Future<void> setLanguage(String languageCode) async {
    if (_currentLanguage?.code == languageCode) {
      return; // No change needed
    }

    _isLoading = true;
    notifyListeners();

    try {
      // Check if translations exist for this language
      final hasTranslations = await heritageSiteDataService.hasTranslations(
        languageCode,
      );

      if (!hasTranslations &&
          languageCode != HeritageSiteService.DEFAULT_LANGUAGE) {
        print(
          'No translations available for $languageCode, falling back to default',
        );
        languageCode = HeritageSiteService.DEFAULT_LANGUAGE;
      }

      // Update the current language
      _currentLanguage = _availableLanguages.firstWhere(
        (lang) => lang.code == languageCode,
        orElse: () => _availableLanguages.first,
      );

      // Save the language preference
      await heritageSiteDataService.setCurrentLanguageCode(languageCode);

      // Notify specific language change listeners
      _notifyLanguageChangeListeners();
    } catch (e) {
      print('Error setting language: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Get a language by code
  Language? getLanguageByCode(String code) {
    try {
      return _availableLanguages.firstWhere((lang) => lang.code == code);
    } catch (e) {
      return null;
    }
  }

  // Method to refresh language list
  Future<void> refreshLanguages() async {
    await _initLanguages();
  }
}
