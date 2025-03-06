import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../config/dev_config.dart';
import '../models/temple.dart';
import '../services/temple_data_manager.dart';
import '../services/location_service.dart';
import '../services/search_history_service.dart';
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
  final _templeDataManager = TempleDataManager();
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

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _loadInitialData();
    _loadRecentSearches();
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
      await _templeDataManager.loadTempleDataFromAssets();

      // Load a sample of temples to show
      await _loadAllTemples();

      print("✅ Initial data load complete");
    } catch (e) {
      print('❌ Error in initial data load: $e');
      _showError('Failed to load temple data. Please restart the app and try again.');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadRecentSearches() async {
    final recentSearches = await _searchHistoryService.getRecentSearches();
    setState(() {
      _recentSearches = recentSearches;
    });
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
            'Please enable location services in your device settings.',
          );
          return;
        }

        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
          if (permission == LocationPermission.denied) {
            _showError(
              'Location permission denied. Please allow location access to find nearby temples.',
            );
            return;
          }
        }

        if (permission == LocationPermission.deniedForever) {
          _showError(
            'Location permission permanently denied. Please enable in app settings.',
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
      final allTemples = await _templeDataManager.getAllTemples();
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
      _showError('Could not get current location: ${e.toString()}');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadAllTemples() async {
    setState(() => _isLoading = true);
    try {
      Position? position;
      if (DevConfig.isDevelopmentMode) {
        position = DevConfig.devLocation;
      } else {
        position = await _locationService.getCurrentLocation();
      }

      final temples = await _templeDataManager.getAllTemples();
      final sortedTemples = _sortTemplesByDistance(temples, position);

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
    } catch (e) {
      print('Error loading all temples: $e');
      _showError('Failed to load temples');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _performSearch(String query) {
    _searchDebouncer?.cancel();
    _searchDebouncer = Timer(const Duration(milliseconds: 300), () async {
      if (query.isEmpty) {
        setState(() {
          _temples = [];
          _isFirstLoad = true;
        });
        return;
      }

      setState(() => _isLoading = true);
      try {
        Position? position;
        if (DevConfig.isDevelopmentMode) {
          position = DevConfig.devLocation;
        } else {
          position = await _locationService.getCurrentLocation();
        }

        final results = await _templeDataManager.searchTemples(query);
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
        _showError('Search failed');
      } finally {
        if (mounted) setState(() => _isLoading = false);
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
                  'Recent Searches',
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
                    'Clear',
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

  @override
  Widget build(BuildContext context) {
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
                      Text(
                        'Temple Guide',
                        style: Theme.of(
                          context,
                        ).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Search bar
                      TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Search temples...',
                          prefixIcon: const Icon(Icons.search),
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
                              label: const Text('Search'),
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
                              label: const Text('Near Me'),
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
                        label: const Text('View All Temples'),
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
                ? 'Search for temples or use nearby search'
                : _viewMode == ViewMode.nearby
                ? 'No temples found nearby\nTry expanding your search'
                : 'No temples found\nTry a different search term',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchDebouncer?.cancel();
    _searchController.dispose();
    _animationController.dispose();
    super.dispose();
  }
}