import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/language_provider.dart';
import '../utils/strings.dart';

/// Mixin that provides optimized language change handling for screens
/// Prevents unnecessary reloads and Hero animation conflicts
mixin LanguageChangeHandlerMixin<T extends StatefulWidget> on State<T> {
  // Private fields for tracking language state
  LanguageProvider? _languageProvider;
  String? _currentLanguageCode;
  bool _isLanguageProviderInitialized = false;

  /// Initialize language provider and listener
  /// Call this in didChangeDependencies()
  void initializeLanguageHandler() {
    if (!_isLanguageProviderInitialized) {
      _languageProvider = Provider.of<LanguageProvider>(context, listen: false);
      _currentLanguageCode = _languageProvider?.currentLanguage?.code;
      _languageProvider?.addLanguageChangeListener(_handleLanguageChange);
      _isLanguageProviderInitialized = true;
    }
  }

  /// Clean up language provider listener
  /// Call this in dispose()
  void disposeLanguageHandler() {
    if (_isLanguageProviderInitialized && _languageProvider != null) {
      _languageProvider!.removeLanguageChangeListener(_handleLanguageChange);
    }
  }

  /// Internal handler that checks if language actually changed
  void _handleLanguageChange() {
    if (!mounted) return;

    final newLanguageCode = _languageProvider?.currentLanguage?.code;

    // Only reload if language actually changed
    if (newLanguageCode != null && newLanguageCode != _currentLanguageCode) {
      _currentLanguageCode = newLanguageCode;

      // Delay the rebuild to prevent Hero conflicts during navigation
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) {
          onLanguageChanged(newLanguageCode);
        }
      });
    }
  }

  /// Override this method in your screen to handle language changes
  /// This will only be called when the language actually changes
  void onLanguageChanged(String newLanguageCode);

  /// Helper method to get current language code
  String getCurrentLanguageCode() {
    return _currentLanguageCode ??
        _languageProvider?.currentLanguage?.code ??
        'eng_Latn';
  }

  /// Helper method to get localized string
  String getLocalizedString(String key) {
    final languageCode = getCurrentLanguageCode();
    return AppStrings.get(key, languageCode);
  }
}
