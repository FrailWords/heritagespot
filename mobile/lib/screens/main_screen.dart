import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../config/dev_config.dart';
import '../models/temple.dart';
import '../providers/language_provider.dart';
import '../services/temple_data_service.dart';
import '../services/location_service.dart';
import '../services/search_history_service.dart';
import '../utils/strings.dart';
import '../widgets/language_selector.dart';
import '../widgets/temple_card.dart';
import '../widgets/temple_card_skeleton.dart';

enum ViewMode { none, nearby, list }

class MainScreen extends StatefulWidget {
  @override
  _MainScreenState createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen>
    with SingleTickerProviderStateMixin {
  final _searchController = TextEditingController();
  final _templeDataService = TempleDataService();
  final _locationService = LocationService();
  final _searchHistoryService = SearchHistoryService();

  late AnimationController _animationController;
  late Animation<double> _headerAnimation;

  List<Temple> _temples = [];
  List<String> _recentSearches = [];
  bool _isLoading = false;
  bool _isFirstLoad = true;
  bool _hasResults = false;
  ViewMode _viewMode = ViewMode.none;
  Position? _userLocation;
  Timer? _searchDebouncer;

  // Store provider reference
  LanguageProvider? _languageProvider;
  bool _isProviderInitialized = false;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _loadInitialData();
    _loadRecentSearches();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Safe way to access provider
    if (!_isProviderInitialized) {
      _languageProvider = Provider.of<LanguageProvider>(context, listen: false);
      _languageProvider?.addLanguageChangeListener(_onLanguageChanged);
      _isProviderInitialized = true;
    }
  }

  @override
  void dispose() {
    // Safe way to clean up
    if (_isProviderInitialized && _languageProvider != null) {
      _languageProvider!.removeLanguageChangeListener(_onLanguageChanged);
    }

    _searchDebouncer?.cancel();
    _searchController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _setupAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _headerAnimation = Tween<double>(begin: 0.3, end: 0.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    try {
      print("🚀 Starting initial data load");

      // Load data from assets into the database if needed
      await _templeDataService.loadTempleDataFromAssets();

      // Load a sample of temples to show
      await _loadAllTemples();

      print("✅ Initial data load complete");
    } catch (e) {
      print('❌ Error in initial data load: $e');
      _showError(_getLocalizedString('error_loading'));
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadRecentSearches() async {
    final recentSearches = await _searchHistoryService.getRecentSearches();
    if (mounted) {
      setState(() {
        _recentSearches = recentSearches;
      });
    }
  }

  List<Temple> _sortTemplesByDistance(
      List<Temple> temples,
      Position? fromPosition,
      ) {
    if (fromPosition == null) return temples;

    return List.from(temples)..sort((a, b) {
      final distanceA = Geolocator.distanceBetween(
        fromPosition.latitude,
        fromPosition.longitude,
        a.location.latitude,
        a.location.longitude,
      );
      final distanceB = Geolocator.distanceBetween(
        fromPosition.latitude,
        fromPosition.longitude,
        b.location.latitude,
        b.location.longitude,
      );
      return distanceA.compareTo(distanceB);
    });
  }

  Future<void> _loadNearbyTemples() async {
    final currentLanguageCode = _languageProvider?.currentLanguage?.code ?? 'eng_Latn';

    setState(() => _isLoading = true);
    try {
      Position position;

      if (DevConfig.isDevelopmentMode) {
        position = DevConfig.devLocation;
        print(
          "Using development location: ${position.latitude}, ${position.longitude}",
        );
      } else {
        bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) {
          _showError(
            _getLocalizedString('location_service_disabled'),
          );
          return;
        }

        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
          if (permission == LocationPermission.denied) {
            _showError(
              _getLocalizedString('location_permission_denied'),
            );
            return;
          }
        }

        if (permission == LocationPermission.deniedForever) {
          _showError(
            _getLocalizedString('location_permission_permanent_denied'),
          );
          return;
        }

        position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.low,
          timeLimit: const Duration(seconds: 10),
        );
      }

      _userLocation = position;

      // Get all temples and filter them by distance
      final allTemples = await _templeDataService.getAllTemples(
          languageCode: currentLanguageCode
      );
      final nearbyTemples = allTemples.where((temple) {
        final distance = _locationService.calculateDistance(
          position.latitude,
          position.longitude,
          temple.location.latitude,
          temple.location.longitude,
        );
        return distance <= 50.0; // 50km radius
      }).toList();

      // Sort by distance
      final sortedTemples = _sortTemplesByDistance(nearbyTemples, position);

      if (mounted) {
        setState(() {
          _temples = sortedTemples;
          _isFirstLoad = false;
          _hasResults = sortedTemples.isNotEmpty;
          _viewMode = ViewMode.nearby;
          _isLoading = false;
        });

        if (_hasResults) {
          _animationController.forward();
        }
      }
    } catch (e) {
      print('Detailed location error: $e');
      _showError(_getLocalizedString('location_error') + ': ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadAllTemples() async {
    final currentLanguageCode = _languageProvider?.currentLanguage?.code ?? 'eng_Latn';

    if (mounted) {
      setState(() => _isLoading = true);
    }

    try {
      Position? position;
      if (DevConfig.isDevelopmentMode) {
        position = DevConfig.devLocation;
      } else {
        position = await _locationService.getCurrentLocation();
      }

      final temples = await _templeDataService.getAllTemples(
          languageCode: currentLanguageCode
      );

      final sortedTemples = _sortTemplesByDistance(temples, position);

      if (mounted) {
        setState(() {
          _temples = sortedTemples;
          _isFirstLoad = false;
          _hasResults = temples.isNotEmpty;
          _viewMode = ViewMode.list;
          _userLocation = position;
        });

        if (_hasResults) {
          _animationController.forward();
        }
      }
    } catch (e) {
      print('Error loading all temples: $e');
      if (mounted) {
        _showError(_getLocalizedString('error_loading'));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _performSearch(String query) {
    _searchDebouncer?.cancel();
    _searchDebouncer = Timer(const Duration(milliseconds: 300), () async {
      if (query.isEmpty) {
        if (mounted) {
          setState(() {
            _temples = [];
            _isFirstLoad = true;
          });
        }
        return;
      }

      final currentLanguageCode = _languageProvider?.currentLanguage?.code ?? 'eng_Latn';

      if (mounted) {
        setState(() => _isLoading = true);
      }

      try {
        Position? position;
        if (DevConfig.isDevelopmentMode) {
          position = DevConfig.devLocation;
        } else {
          position = await _locationService.getCurrentLocation();
        }

        final results = await _templeDataService.searchTemples(
            query,
            languageCode: currentLanguageCode
        );

        final sortedResults = _sortTemplesByDistance(results, position);

        if (mounted) {
          // Save the search term if we got results
          if (results.isNotEmpty) {
            await _searchHistoryService.addSearch(query);
            await _loadRecentSearches();
          }

          setState(() {
            _temples = sortedResults;
            _isFirstLoad = false;
            _hasResults = results.isNotEmpty;
            _userLocation = position;
          });

          if (_hasResults) {
            _animationController.forward();
          }
        }
      } catch (e) {
        print('Error searching temples: $e');
        if (mounted) {
          _showError(_getLocalizedString('search_failed'));
        }
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    });
  }

  Widget _buildRecentSearches() {
    if (_recentSearches.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4.0, bottom: 8.0),
            child: Row(
              children: [
                Icon(
                  Icons.history,
                  size: 16,
                  color: Colors.grey[600],
                ),
                const SizedBox(width: 4),
                Text(
                  _getLocalizedString('recent_searches'),
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () async {
                    await _searchHistoryService.clearSearches();
                    await _loadRecentSearches();
                  },
                  child: Text(
                    _getLocalizedString('clear'),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.blue[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _recentSearches.map((search) {
              return InkWell(
                onTap: () {
                  _searchController.text = search;
                  _performSearch(search);
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.grey[300]!,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.search,
                        size: 14,
                        color: Colors.grey[700],
                      ),
                      const SizedBox(width: 6),
                      Text(
                        search,
                        style: TextStyle(
                          color: Colors.grey[800],
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
    );
  }

  // Helper method to get localized strings
  String _getLocalizedString(String key) {
    final languageCode = _languageProvider?.currentLanguage?.code ?? 'eng_Latn';
    return AppStrings.get(key, languageCode);
  }

  // Determine text direction based on language
  TextDirection _getTextDirectionForLanguage(String languageCode) {
    // RTL languages (Arabic/Urdu scripts)
    if (languageCode == 'urd_Arab' ||
        languageCode == 'kas_Arab' ||
        languageCode == 'snd_Arab') {
      return TextDirection.rtl;
    }
    return TextDirection.ltr;
  }

  // Handle language change to reload data
  void _onLanguageChanged() {
    print("🌍 Language changed - reloading data");
    // Reload temples based on current view mode
    if (mounted) {
      switch (_viewMode) {
        case ViewMode.nearby:
          if (_userLocation != null) {
            _loadNearbyTemples();
          } else {
            _loadAllTemples();
          }
          break;
        case ViewMode.list:
          _loadAllTemples();
          break;
        case ViewMode.none:
        // Do nothing for now
          break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Get current language code
    final languageCode = _languageProvider?.currentLanguage?.code ?? 'eng_Latn';

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Animated Header
            AnimatedBuilder(
              animation: _headerAnimation,
              builder: (context, child) {
                return Container(
                  padding: const EdgeInsets.all(16),
                  alignment: Alignment(0, _headerAnimation.value),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _getLocalizedString('app_name'),
                              style: Theme.of(
                                context,
                              ).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).primaryColor,
                              ),
                            ),
                          ),
                          // Language selector
                          const LanguageSelector(
                            compact: true,
                            showNativeNames: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Search bar
                      TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: _getLocalizedString('search_temples'),
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              _performSearch('');
                            },
                          )
                              : null,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: Colors.grey[100],
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                        onChanged: _performSearch,
                        // Text direction based on language
                        textDirection: _getTextDirectionForLanguage(languageCode),
                        textAlign: _getTextDirectionForLanguage(languageCode) == TextDirection.rtl
                            ? TextAlign.right
                            : TextAlign.left,
                      ),

                      // Recent searches
                      _buildRecentSearches(),

                      const SizedBox(height: 16),

                      // Action Buttons
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                if (_searchController.text.isNotEmpty) {
                                  _performSearch(_searchController.text);
                                }
                              },
                              icon: const Icon(Icons.search),
                              label: Text(_getLocalizedString('search')),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Theme.of(context).primaryColor,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _loadNearbyTemples,
                              icon: const Icon(Icons.near_me),
                              label: Text(_getLocalizedString('near_me')),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // View All Button
                      TextButton.icon(
                        onPressed: _loadAllTemples,
                        icon: const Icon(Icons.list),
                        label: Text(_getLocalizedString('view_all')),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.grey[700],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            // Content Area
            Expanded(
              child:
              _isLoading
                  ? ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: 5, // Show 5 skeleton items while loading
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: TempleCardSkeleton(),
                  );
                },
              )
                  : _temples.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _temples.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: TempleCard(
                      temple: _temples[index],
                      userLocation: _userLocation,
                      showDistance: true,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _isFirstLoad
                ? Icons.search
                : _viewMode == ViewMode.nearby
                ? Icons.location_off
                : Icons.search_off,
            size: 64,
            color: Colors.grey,
          ),
          const SizedBox(height: 16),
          Text(
            _isFirstLoad
                ? _getLocalizedString('search_temples')
                : _viewMode == ViewMode.nearby
                ? _getLocalizedString('no_temples_nearby') + '\n' +
                _getLocalizedString('try_expanding_search')
                : _getLocalizedString('no_temples_found') + '\n' +
                _getLocalizedString('try_different_search'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}