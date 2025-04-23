import 'dart:async';
import 'dart:math' show min;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import '../config/dev_config.dart';
import '../models/heritage_site.dart';
import '../providers/language_provider.dart';
import '../screens/heritage_site_detail_screen.dart';
import '../screens/regional_browse_screen.dart';
import '../screens/splash_screen.dart';
import '../services/heritage_site_service.dart';
import '../services/location_service.dart';
import '../services/network_service.dart';
import '../theme/heritage_theme.dart';
import '../utils/strings.dart';
import '../widgets/heritage_site_card.dart';
import '../widgets/language_selector.dart';
import '../widgets/site_card_skeleton.dart';

enum ViewMode { none, nearby, browse, list }

class MainScreen extends StatefulWidget {
  @override
  _MainScreenState createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen>
    with SingleTickerProviderStateMixin {
  final _heritageSiteService = HeritageSiteService();
  final _locationService = LocationService();
  final _networkService = NetworkService();
  final RefreshController _refreshController = RefreshController();

  List<HeritageSite> _sites = [];
  bool _isLoading = true;
  bool _isFirstLoad = true;
  bool _hasResults = false;
  bool _showLoadingOverlay = true; // Show loading overlay initially
  ViewMode _viewMode = ViewMode.none;
  Position? _userLocation;
  String _selectedSiteType = 'all'; // Default to showing all types
  bool _isOffline = false;

  // Loading progress
  double _loadingProgress = 0.0;
  String _loadingMessage = "Loading data...";
  Timer? _progressTimer;

  // Store provider reference
  LanguageProvider? _languageProvider;
  bool _isProviderInitialized = false;

  final int _initialPageSize = 5;
  bool _isLoadingMore = false;
  bool _hasMoreItems = true;
  final ScrollController _scrollController = ScrollController();
  List<HeritageSite> _allLoadedSites = [];

  @override
  void initState() {
    super.initState();
    _startLoadingAnimation();
    _checkConnectivity();
    _scrollController.addListener(_scrollListener);
    // Move data loading to didChangeDependencies
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Access provider only in didChangeDependencies
    if (!_isProviderInitialized) {
      _languageProvider = Provider.of<LanguageProvider>(context, listen: false);
      _languageProvider?.addLanguageChangeListener(_onLanguageChanged);
      _isProviderInitialized = true;

      // Now it's safe to load data
      _loadInitialData();
    }
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    _refreshController.dispose();
    _scrollController.removeListener(_scrollListener);
    _scrollController.dispose();
    // Safe way to clean up
    if (_isProviderInitialized && _languageProvider != null) {
      _languageProvider!.removeLanguageChangeListener(_onLanguageChanged);
    }
    super.dispose();
  }

  void _scrollListener() {
    if (_scrollController.position.extentAfter < 500 &&
        !_isLoadingMore &&
        _hasMoreItems) {
      _loadMoreSites();
    }
  }

  Future<void> _onRefresh() async {
    try {
      // Clear caches to force fresh data
      _heritageSiteService.clearSearchCache();

      if (_viewMode == ViewMode.nearby && _userLocation != null) {
        await _loadNearbySites();
      } else {
        await _loadAllSites();
      }
      _refreshController.refreshCompleted();
    } catch (e) {
      _refreshController.refreshFailed();
      print('Refresh error: $e');
    }
  }

  void _loadMoreSites() {
    if (_allLoadedSites.isEmpty || _isLoadingMore || !_hasMoreItems) return;

    setState(() {
      _isLoadingMore = true;
    });

    final currentCount = _sites.length;
    final nextBatchSize = 10;
    final endIndex = min(currentCount + nextBatchSize, _allLoadedSites.length);

    setState(() {
      _sites = _allLoadedSites.sublist(0, endIndex);
      _isLoadingMore = false;
      _hasMoreItems = endIndex < _allLoadedSites.length;
    });
  }

  void _checkConnectivity() async {
    final isConnected = await _networkService.isConnected();
    setState(() {
      _isOffline = !isConnected;
    });

    // Listen for connectivity changes
    _networkService.connectivityStream.listen((result) {
      setState(() {
        _isOffline = result == ConnectivityResult.none;
      });
    });
  }

  void _startLoadingAnimation() {
    // Make the progress more predictable and evenly distributed
    _progressTimer = Timer.periodic(Duration(milliseconds: 100), (timer) {
      if (_loadingProgress < 0.85) {
        // Slow down the progress as it gets closer to completion
        double increment = 0.01;
        if (_loadingProgress > 0.7) {
          increment = 0.005;
        } else if (_loadingProgress > 0.5) {
          increment = 0.008;
        }

        setState(() {
          _loadingProgress += increment;

          // Update loading message based on progress
          if (_loadingProgress < 0.3) {
            _loadingMessage = "Loading languages...";
          } else if (_loadingProgress < 0.6) {
            _loadingMessage = "Processing heritage sites...";
          } else if (_loadingProgress < 0.85) {
            _loadingMessage = "Preparing view...";
          }
        });
      } else {
        timer.cancel();
      }
    });
  }

  Future<void> _loadInitialData() async {
    try {
      print("🚀 Starting initial data load");

      // Ensure data is loaded if not already done in AppInitializer
      final currentLanguageCode =
          _languageProvider?.currentLanguage?.code ?? 'eng_Latn';
      print("Loading data for language: $currentLanguageCode");

      // Check if we have cached search results
      if (_heritageSiteService.hasCachedResults()) {
        setState(() {
          _sites = _heritageSiteService.getCachedSearchResults();
          _hasResults = _sites.isNotEmpty;
          _viewMode = ViewMode.list;
          _isFirstLoad = false;
        });
      } else {
        // Otherwise load all sites
        await _loadAllSites();
      }

      print("✅ Initial data load complete");
    } catch (e) {
      print('❌ Error in initial data load: $e');
      // Don't call _showError here as context might not be available
      // We'll handle it in the finally block
    } finally {
      if (mounted) {
        // Complete the progress bar
        setState(() {
          _loadingProgress = 1.0;
          _isLoading = false;
        });

        // Cancel the progress timer if it's still running
        _progressTimer?.cancel();

        // Add a slight delay before hiding the overlay
        Future.delayed(Duration(milliseconds: 500), () {
          if (mounted) {
            setState(() {
              _showLoadingOverlay = false;
            });
          }
        });
      }
    }
  }

  List<HeritageSite> _sortSitesByDistance(
    List<HeritageSite> sites,
    Position? fromPosition,
  ) {
    if (fromPosition == null) return sites;

    return List.from(sites)..sort((a, b) {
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

  Future<void> _loadNearbySites() async {
    // Hide keyboard when loading nearby sites
    FocusScope.of(context).unfocus();

    final currentLanguageCode =
        _languageProvider?.currentLanguage?.code ?? 'eng_Latn';
    print("Loading nearby sites in language: $currentLanguageCode");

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

      // Get nearby sites from service
      List<HeritageSite> nearbySites = await _heritageSiteService
          .getNearbyHeritageSites(
            position.latitude,
            position.longitude,
            50.0, // 50km radius
            languageCode: currentLanguageCode,
          );

      print("Found ${nearbySites.length} sites within 50km radius");

      // Filter by site type if needed
      if (_selectedSiteType != 'all') {
        nearbySites =
            nearbySites
                .where((site) => site.type == _selectedSiteType)
                .toList();
        print(
          "Filtered to ${nearbySites.length} sites of type $_selectedSiteType",
        );
      }

      // Sort by distance
      final sortedSites = _sortSitesByDistance(nearbySites, position);

      if (mounted) {
        setState(() {
          _sites = sortedSites;
          _isFirstLoad = false;
          _hasResults = sortedSites.isNotEmpty;
          _viewMode = ViewMode.nearby;
          _isLoading = false;

          // Cache these results too
          _heritageSiteService.cacheSearchResults(sortedSites);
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

  Future<void> _loadAllSites() async {
    // Hide keyboard when loading all sites
    FocusScope.of(context).unfocus();

    final currentLanguageCode =
        _languageProvider?.currentLanguage?.code ?? 'eng_Latn';
    print("Loading all sites in language: $currentLanguageCode");

    if (mounted) {
      setState(() => _isLoading = true);
    }

    try {
      Position? position;
      if (DevConfig.isDevelopmentMode) {
        position = DevConfig.devLocation;
      } else {
        try {
          position = await _locationService.getCurrentLocation();
        } catch (e) {
          print('Location error (non-critical): $e');
        }
      }

      // Get all sites from the service
      List<HeritageSite> allSites = await _heritageSiteService.getAllSites(
        languageCode: currentLanguageCode,
        siteType: _selectedSiteType != 'all' ? _selectedSiteType : null,
      );

      print("Found ${allSites.length} total sites in $currentLanguageCode");

      // Sort sites by distance if position is available
      final sortedSites =
          position != null
              ? _sortSitesByDistance(allSites, position)
              : allSites;

      // Store all loaded sites
      _allLoadedSites = sortedSites;

      // Only display the initial batch
      final initialSites =
          sortedSites.length > _initialPageSize
              ? sortedSites.sublist(0, _initialPageSize)
              : sortedSites;

      if (mounted) {
        setState(() {
          _sites = initialSites;
          _isFirstLoad = false;
          _hasResults = allSites.isNotEmpty;
          _viewMode = ViewMode.list;
          _userLocation = position;
          _hasMoreItems = sortedSites.length > _initialPageSize;

          // Cache these results
          _heritageSiteService.cacheSearchResults(sortedSites);
        });
      }
    } catch (e) {
      print('Error loading all sites: $e');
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
      MaterialPageRoute(
        builder:
            (context) =>
                RegionalBrowseScreen(initialSiteType: _selectedSiteType),
      ),
    );
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
      );
    }
  }

  // Helper method to get localized strings
  String _getLocalizedString(String key) {
    final languageCode = _languageProvider?.currentLanguage?.code ?? 'eng_Latn';
    return AppStrings.get(key, languageCode);
  }

  // Handle language change to reload data
  void _onLanguageChanged() {
    print("🌍 Language changed - reloading data");
    final newLanguage = _languageProvider?.currentLanguage?.code ?? 'eng_Latn';
    print("New language: $newLanguage");

    // Clear cached search results
    _heritageSiteService.clearSearchCache();

    // Reset state before reloading
    if (mounted) {
      setState(() {
        _isFirstLoad = true;
        _isLoading = true;
        _sites = [];
      });

      // Use a small delay to allow UI to update
      Future.delayed(Duration(milliseconds: 100), () {
        // Then reload based on current view mode
        if (mounted) {
          switch (_viewMode) {
            case ViewMode.nearby:
              if (_userLocation != null) {
                _loadNearbySites();
              } else {
                _loadAllSites();
              }
              break;
            case ViewMode.list:
              _loadAllSites();
              break;
            case ViewMode.browse:
            // Do nothing, as browse is handled by RegionalBrowseScreen
              break;
            case ViewMode.none:
              _loadAllSites(); // Default to showing all sites
              break;
          }
        }
      });
    }
  }

  // Handle site type selection change
  void _onSiteTypeChanged(String? newType) {
    if (newType != null && newType != _selectedSiteType) {
      setState(() {
        _selectedSiteType = newType;
        // Reload the current view with the new site type filter
        if (_viewMode == ViewMode.nearby && _userLocation != null) {
          _loadNearbySites();
        } else {
          _loadAllSites();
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
                ? HeritageTheme.getSiteIcon(_selectedSiteType)
                : _viewMode == ViewMode.nearby
                ? Icons.location_off
                : Icons.search_off,
            size: 64,
            color: Colors.grey,
          ),
          const SizedBox(height: 16),
          Text(
            _isFirstLoad
                ? _getLocalizedString('explore_heritage')
                : _viewMode == ViewMode.nearby
                ? _getLocalizedString('no_sites_nearby') +
                    '\n' +
                    _getLocalizedString('try_expanding_search')
                : _getLocalizedString('no_sites_found') +
                    '\n' +
                    _getLocalizedString('try_different_search'),
            textAlign: TextAlign.center,
            style: HeritageTheme.bodyLarge.copyWith(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Get current language code
    final languageCode = _languageProvider?.currentLanguage?.code ?? 'eng_Latn';

    // Show the loading overlay if needed
    if (_showLoadingOverlay) {
      return SplashScreen(
        initializationStatus: _loadingMessage,
        loadingProgress: _loadingProgress,
      );
    }

    return Scaffold(
      backgroundColor: HeritageTheme.background,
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
                              style: HeritageTheme.headingMedium.copyWith(
                                color: HeritageTheme.primary,
                              ),
                            ),
                            // Localized tagline with text wrapping
                            Text(
                              _getLocalizedString('app_tagline'),
                              style: HeritageTheme.bodySmall.copyWith(
                                color: HeritageTheme.secondary,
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

                  // Offline indicator
                  if (_isOffline)
                    Container(
                      margin: const EdgeInsets.only(top: 8, bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade100,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.amber.shade300),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.wifi_off,
                            color: Colors.amber.shade800,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _getLocalizedString('offline_mode'),
                              style: TextStyle(color: Colors.amber.shade800),
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 24),

                  // Action Buttons - using the new improved version
                  _buildActionButtons(),
                ],
              ),
            ),

            // Site Type Filter - using the enhanced version
            _buildEnhancedSiteTypeSelector(),

            // Content Area
            Expanded(
              child: SmartRefresher(
                controller: _refreshController,
                onRefresh: _onRefresh,
                child:
                    _isLoading
                        ? ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: 5,
                          itemBuilder: (context, index) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: SiteCardSkeleton(),
                            );
                          },
                        )
                        : _sites.isEmpty
                        ? _buildEmptyState()
                        : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(16),
                          itemCount: _sites.length + (_hasMoreItems ? 1 : 0),
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          itemBuilder: (context, index) {
                            // Show loading indicator at the end
                            if (index == _sites.length) {
                              return Center(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.0,
                                    color: HeritageTheme.primary,
                                  ),
                                ),
                              );
                            }

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder:
                                          (context) => HeritageSiteDetailScreen(
                                            site: _sites[index],
                                          ),
                                    ),
                                  );
                                },
                                child: HeritageSiteCard(
                                  site: _sites[index],
                                  userLocation: _userLocation,
                                  showDistance: true,
                                ),
                              ),
                            );
                          },
                        ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Build a more visible site type selector with title and arrows
  Widget _buildEnhancedSiteTypeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title row with hint about scrolling
        Padding(
          padding: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 8.0),
          child: Row(
            children: [
              Text(
                _getLocalizedString('browse_by_type'),
                style: HeritageTheme.bodyMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: HeritageTheme.textDark,
                ),
              ),
              SizedBox(width: 8),
              Icon(Icons.swipe, size: 18, color: HeritageTheme.textMedium),
              Expanded(
                child: Text(
                  _getLocalizedString('swipe_to_see_more'),
                  style: HeritageTheme.bodySmall.copyWith(
                    color: HeritageTheme.textMedium,
                    fontStyle: FontStyle.italic,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),

        // Site type scrollable selector with visual indicator
        Container(
          height: 48,
          margin: EdgeInsets.only(bottom: 16),
          child: Stack(
            children: [
              // Scrollable site types
              ListView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _buildSiteTypeChip('all', 'all_sites', Icons.location_on),
                  _buildSiteTypeChip('temple', 'temples', Icons.temple_hindu),
                  _buildSiteTypeChip('mosque', 'mosques', Icons.mosque),
                  _buildSiteTypeChip('church', 'churches', Icons.church),
                  _buildSiteTypeChip('monument', 'monuments', Icons.castle),
                ],
              ),

              // Right fade indicator to show more content
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                child: Container(
                  width: 32,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerRight,
                      end: Alignment.centerLeft,
                      colors: [
                        HeritageTheme.background,
                        HeritageTheme.background.withOpacity(0),
                      ],
                    ),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.chevron_right,
                      size: 24,
                      color: HeritageTheme.textLight,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Updated site type chip with more visual emphasis
  Widget _buildSiteTypeChip(String type, String labelKey, IconData icon) {
    final isSelected = _selectedSiteType == type;
    final color =
        type == 'all'
            ? HeritageTheme.primary
            : HeritageTheme.getSiteColor(type);

    return Padding(
      padding: const EdgeInsets.only(right: 12.0),
      child: FilterChip(
        label: Text(
          _getLocalizedString(labelKey),
          style: TextStyle(
            color: isSelected ? Colors.white : HeritageTheme.textMedium,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        selected: isSelected,
        onSelected: (_) => _onSiteTypeChanged(type),
        backgroundColor: isSelected ? color : color.withOpacity(0.1),
        selectedColor: color,
        checkmarkColor: Colors.white,
        avatar: Icon(icon, color: isSelected ? Colors.white : color, size: 18),
        elevation: isSelected ? 2 : 0,
        padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      ),
    );
  }

  // Updated action buttons without the redundant View All button
  Widget _buildActionButtons() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _navigateToRegionalBrowse,
                icon: const Icon(Icons.explore),
                label: Text(_getLocalizedString('browse_by_region')),
                style: ElevatedButton.styleFrom(
                  backgroundColor: HeritageTheme.primary,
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
              child:
                  _viewMode == ViewMode.nearby
                      ? ElevatedButton.icon(
                        onPressed: _loadAllSites, // Reset to all sites
                        icon: const Icon(Icons.clear),
                        label: Text(_getLocalizedString('show_all')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: HeritageTheme.info,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      )
                      : ElevatedButton.icon(
                        onPressed: _loadNearbySites,
                        icon: const Icon(Icons.near_me),
                        label: Text(_getLocalizedString('near_me')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: HeritageTheme.success,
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
      ],
    );
  }
}
