import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:heritage_spot/screens/regional_browse_screen.dart';
import 'package:heritage_spot/screens/temple_detail_screen.dart';
import 'package:provider/provider.dart';

import '../config/dev_config.dart';
import '../models/temple.dart';
import '../providers/language_provider.dart';
import '../services/location_service.dart';
import '../services/temple_data_service.dart';
import '../utils/strings.dart';
import '../widgets/language_selector.dart';
import '../widgets/temple_card.dart';
import '../widgets/temple_card_skeleton.dart';

enum ViewMode { none, nearby, browse, list }

class MainScreen extends StatefulWidget {
  @override
  _MainScreenState createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen>
    with SingleTickerProviderStateMixin {
  final _templeDataService = TempleDataService();
  final _locationService = LocationService();

  List<Temple> _temples = [];
  bool _isLoading = true;
  bool _isFirstLoad = true;
  bool _hasResults = false;
  ViewMode _viewMode = ViewMode.none;
  Position? _userLocation;

  // Store provider reference
  LanguageProvider? _languageProvider;
  bool _isProviderInitialized = false;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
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
    super.dispose();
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
    // Hide keyboard when loading nearby temples
    FocusScope.of(context).unfocus();

    final currentLanguageCode =
        _languageProvider?.currentLanguage?.code ?? 'eng_Latn';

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
          _showError(_getLocalizedString('location_service_disabled'));
          return;
        }

        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
          if (permission == LocationPermission.denied) {
            _showError(_getLocalizedString('location_permission_denied'));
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
        languageCode: currentLanguageCode,
      );
      final nearbyTemples =
          allTemples.where((temple) {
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

          // Cache these results too
          _templeDataService.cacheSearchResults(sortedTemples, '');
        });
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
    // Hide keyboard when loading all temples
    FocusScope.of(context).unfocus();

    final currentLanguageCode =
        _languageProvider?.currentLanguage?.code ?? 'eng_Latn';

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
        languageCode: currentLanguageCode,
      );

      final sortedTemples = _sortTemplesByDistance(temples, position);

      if (mounted) {
        setState(() {
          _temples = sortedTemples;
          _isFirstLoad = false;
          _hasResults = temples.isNotEmpty;
          _viewMode = ViewMode.list;
          _userLocation = position;

          // Cache these results
          _templeDataService.cacheSearchResults(sortedTemples, '');
        });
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

  void _navigateToRegionalBrowse() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => RegionalBrowseScreen()),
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

    // Reset state before reloading
    if (mounted) {
      setState(() {
        _isFirstLoad = true;
        _isLoading = true;
        _temples = [];
      });

      // Use a small delay to allow UI to update
      Future.delayed(Duration(milliseconds: 100), () {
        // Then reload based on current view mode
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
            case ViewMode.browse:
              // Do nothing, as browse is handled by RegionalBrowseScreen
              break;
            case ViewMode.none:
              _loadAllTemples(); // Default to showing all temples
              break;
          }
        }
      });
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _isFirstLoad
                ? Icons.temple_hindu
                : _viewMode == ViewMode.nearby
                ? Icons.location_off
                : Icons.search_off,
            size: 64,
            color: Colors.grey,
          ),
          const SizedBox(height: 16),
          Text(
            _isFirstLoad
                ? _getLocalizedString('explore_temples')
                : _viewMode == ViewMode.nearby
                ? _getLocalizedString('no_temples_nearby') +
                    '\n' +
                    _getLocalizedString('try_expanding_search')
                : _getLocalizedString('no_temples_found') +
                    '\n' +
                    _getLocalizedString('try_different_search'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey, fontSize: 16),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Get current language code
    final languageCode = _languageProvider?.currentLanguage?.code ?? 'eng_Latn';

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      // App Icon
                      Image.asset(
                        'assets/icon/icon.png',
                        width: 32,
                        height: 32,
                      ),
                      const SizedBox(width: 12),
                      // Add proper spacing between icon and text
                      Expanded(
                        // This is the key change - wrap the Column in Expanded
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // App name
                            Text(
                              'HeritageSpot',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF8f5a3e),
                              ),
                            ),
                            // Localized tagline with text wrapping
                            Text(
                              _getLocalizedString('app_tagline'),
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF9b6a4f),
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 2,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 5),
                      // Language selector
                      const LanguageSelector(
                        compact: true,
                        showNativeNames: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _navigateToRegionalBrowse,
                          icon: const Icon(Icons.explore),
                          label: Text(_getLocalizedString('browse_by_region')),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepOrange,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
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
                            padding: const EdgeInsets.symmetric(vertical: 12),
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
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        itemBuilder: (context, index) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: GestureDetector(
                              onTap: () {
                                // Navigate to detail screen, preserving our state
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder:
                                        (context) => TempleDetailScreen(
                                          temple: _temples[index],
                                        ),
                                  ),
                                );
                              },
                              child: TempleCard(
                                temple: _temples[index],
                                userLocation: _userLocation,
                                showDistance: true,
                              ),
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
}
