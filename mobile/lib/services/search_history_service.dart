import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class SearchHistoryService {
  static const String _key = 'recent_searches';
  static const int _maxSearches = 5;

  Future<List<String>> getRecentSearches() async {
    final prefs = await SharedPreferences.getInstance();
    final String? searchesJson = prefs.getString(_key);

    if (searchesJson == null) {
      return [];
    }

    try {
      final List<dynamic> searches = json.decode(searchesJson);
      return searches.cast<String>();
    } catch (e) {
      print('Error parsing recent searches: $e');
      return [];
    }
  }

  Future<void> addSearch(String query) async {
    if (query.trim().isEmpty) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final List<String> searches = await getRecentSearches();

    // Remove the query if it already exists to avoid duplicates
    searches.removeWhere((search) => search.toLowerCase() == query.toLowerCase());

    // Add the query to the beginning of the list
    searches.insert(0, query);

    // Limit the number of saved searches
    if (searches.length > _maxSearches) {
      searches.removeLast();
    }

    await prefs.setString(_key, json.encode(searches));
  }

  Future<void> clearSearches() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}