import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../config/dev_config.dart';
import '../models/temple.dart';
import '../services/api_service.dart';
import '../services/database_service.dart';
import '../services/location_service.dart';
import '../widgets/temple_card.dart';

enum ViewMode { none, nearby, list }

class MainScreen extends StatefulWidget {
  @override
  _MainScreenState createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen>
    with SingleTickerProviderStateMixin {
  final _searchController = TextEditingController();
  final _apiService = ApiService();
  final _dbService = DatabaseService();
  final _locationService = LocationService();

  late AnimationController _animationController;
  late Animation<double> _headerAnimation;

  List<Temple> _temples = [];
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
    try {
      print("🚀 Starting initial data load");

      try {
        final dbTemples = await _dbService.getAllTemples();
        if (dbTemples.isNotEmpty) {
          print("📚 Found ${dbTemples.length} temples in database");
          return;
        }
      } catch (e) {
        print('Database access error: $e');
        // If database error, continue to API fetch
      }

      print("💾 Database empty or error, fetching from API");
      final temples = await _apiService.getTemples();
      print("🌐 Fetched ${temples.length} temples from API");

      for (var temple in temples) {
        try {
          print("💾 Saving temple: ${temple.name}");
          await _dbService.saveTemple(temple);
        } catch (e) {
          print('Error saving temple ${temple.name}: $e');
          // If it's a readonly error, break and let the user refresh
          if (e.toString().contains('SQLITE_READONLY')) {
            _showError('Please restart the app to complete setup');
            break;
          }
        }
      }
    } catch (e) {
      print('❌ Error in initial data load: $e');
      _showError('Failed to load temple data. Please check your connection and try again.');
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
    setState(() => _isLoading = true);
    try {
      Position position;

      if (DevConfig.isDevelopmentMode) {
        position = DevConfig.devLocation;
        print(
          "Using development location (Tirupati): ${position.latitude}, ${position.longitude}",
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
      final temples = await _dbService.getNearbyTemples(
        position.latitude,
        position.longitude,
        50.0, // 50km radius
      );

      if (mounted) {
        setState(() {
          _temples = temples;
          _isFirstLoad = false;
          _hasResults = temples.isNotEmpty;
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

      final temples = await _dbService.getAllTemples();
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

        final results = await _dbService.searchTemples(query);
        final sortedResults = _sortTemplesByDistance(results, position);

        if (mounted) {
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
                      ? const Center(child: CircularProgressIndicator())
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
