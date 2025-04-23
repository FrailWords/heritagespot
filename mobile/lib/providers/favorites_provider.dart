import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FavoritesProvider with ChangeNotifier {
  Set<String> _favoriteSiteIds = {};

  Set<String> get favoriteSiteIds => _favoriteSiteIds;

  bool isFavorite(String siteId) {
    return _favoriteSiteIds.contains(siteId);
  }

  Future<void> toggleFavorite(String siteId) async {
    if (_favoriteSiteIds.contains(siteId)) {
      _favoriteSiteIds.remove(siteId);
    } else {
      _favoriteSiteIds.add(siteId);
    }
    notifyListeners();

    // Save to SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    prefs.setStringList('favorite_sites', _favoriteSiteIds.toList());
  }

  Future<void> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final savedFavorites = prefs.getStringList('favorite_sites');
    if (savedFavorites != null) {
      _favoriteSiteIds = savedFavorites.toSet();
      notifyListeners();
    }
  }
}
