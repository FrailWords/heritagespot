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
import '../widgets/site_card_skeleton.dart';
import 'language_settings.dart';

enum ViewMode { none, nearby, browse, list }

class MainScreenWithBottomNav extends StatefulWidget {
  @override
  _MainScreenWithBottomNavState createState() =>
      _MainScreenWithBottomNavState();
}

class _MainScreenWithBottomNavState extends State<MainScreenWithBottomNav> {
  final _heritageSiteService = HeritageSiteService();
  final _locationService = LocationService();
  final _networkService = NetworkService();
  final RefreshController _refreshController = RefreshController();

  // Create separate scroll controllers for each tab
  final ScrollController _homeScrollController = ScrollController();
  final ScrollController _nearMeScrollController = ScrollController();

  int _selectedIndex = 0;
  List<HeritageSite> _sites = [];
  bool _isLoading = true;
  bool _isFirstLoad = true;
  bool _hasResults = false;
  bool _showLoadingOverlay = true;
  ViewMode _viewMode = ViewMode.none;
  Position? _userLocation;
  String _selectedSiteType = 'all';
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
  List<HeritageSite> _allLoadedSites = [];

  void _onItemTapped(int index) {
    if (index == 2 && _selectedIndex != 2) {
      // Near Me tab
      _loadNearbySites();
    } else if (index == 0 && _selectedIndex != 0) {
      // Home tab
      _loadAllSites();
    }

    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  void initState() {
    super.initState();
    _startLoadingAnimation();
    _checkConnectivity();
    _setupScrollListeners();
  }

  void _setupScrollListeners() {
    _homeScrollController.addListener(() {
      _scrollListener(_homeScrollController);
    });

    _nearMeScrollController.addListener(() {
      _scrollListener(_nearMeScrollController);
    });
  }

  void _scrollListener(ScrollController controller) {
    if (controller.hasClients &&
        controller.position.extentAfter < 500 &&
        !_isLoadingMore &&
        _hasMoreItems) {
      _loadMoreSites();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (!_isProviderInitialized) {
      _languageProvider = Provider.of<LanguageProvider>(context, listen: false);
      _languageProvider?.addLanguageChangeListener(_onLanguageChanged);
      _isProviderInitialized = true;
      _loadInitialData();
    }
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    _refreshController.dispose();
    _homeScrollController.dispose();
    _nearMeScrollController.dispose();
    if (_isProviderInitialized && _languageProvider != null) {
      _languageProvider!.removeLanguageChangeListener(_onLanguageChanged);
    }
    super.dispose();
  }

  Future<void> _onRefresh() async {
    try {
      _heritageSiteService.clearSearchCache();

      if (_selectedIndex == 2) {
        // Near Me tab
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

    _networkService.connectivityStream.listen((result) {
      setState(() {
        _isOffline = result == ConnectivityResult.none;
      });
    });
  }

  void _startLoadingAnimation() {
    _progressTimer = Timer.periodic(Duration(milliseconds: 100), (timer) {
      if (_loadingProgress < 0.85) {
        double increment = 0.01;
        if (_loadingProgress > 0.7) {
          increment = 0.005;
        } else if (_loadingProgress > 0.5) {
          increment = 0.008;
        }

        setState(() {
          _loadingProgress += increment;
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
      final currentLanguageCode =
          _languageProvider?.currentLanguage?.code ?? 'eng_Latn';

      if (_heritageSiteService.hasCachedResults()) {
        setState(() {
          _sites = _heritageSiteService.getCachedSearchResults();
          _hasResults = _sites.isNotEmpty;
          _isFirstLoad = false;
        });
      } else {
        await _loadAllSites();
      }
    } catch (e) {
      print('Error in initial data load: $e');
    } finally {
      if (mounted) {
        setState(() {
          _loadingProgress = 1.0;
          _isLoading = false;
        });

        _progressTimer?.cancel();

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
    FocusScope.of(context).unfocus();

    final currentLanguageCode =
        _languageProvider?.currentLanguage?.code ?? 'eng_Latn';

    setState(() => _isLoading = true);
    try {
      Position position;

      if (DevConfig.isDevelopmentMode) {
        position = DevConfig.devLocation;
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

      List<HeritageSite> nearbySites = await _heritageSiteService
          .getNearbyHeritageSites(
            position.latitude,
            position.longitude,
            50.0,
            languageCode: currentLanguageCode,
          );

      if (_selectedSiteType != 'all') {
        nearbySites =
            nearbySites
                .where((site) => site.type == _selectedSiteType)
                .toList();
      }

      final sortedSites = _sortSitesByDistance(nearbySites, position);

      if (mounted) {
        setState(() {
          _sites = sortedSites;
          _isFirstLoad = false;
          _hasResults = sortedSites.isNotEmpty;
          _viewMode = ViewMode.nearby;
          _isLoading = false;
          _heritageSiteService.cacheSearchResults(sortedSites);
        });
      }
    } catch (e) {
      _showError(_getLocalizedString('location_error') + ': ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadAllSites() async {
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
        try {
          position = await _locationService.getCurrentLocation();
        } catch (e) {
          print('Location error (non-critical): $e');
        }
      }

      List<HeritageSite> allSites = await _heritageSiteService.getAllSites(
        languageCode: currentLanguageCode,
        siteType: _selectedSiteType != 'all' ? _selectedSiteType : null,
      );

      final sortedSites =
          position != null
              ? _sortSitesByDistance(allSites, position)
              : allSites;
      _allLoadedSites = sortedSites;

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
          _heritageSiteService.cacheSearchResults(sortedSites);
        });
      }
    } catch (e) {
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

  String _getLocalizedString(String key) {
    final languageCode = _languageProvider?.currentLanguage?.code ?? 'eng_Latn';
    return AppStrings.get(key, languageCode);
  }

  void _onLanguageChanged() {
    final newLanguage = _languageProvider?.currentLanguage?.code ?? 'eng_Latn';

    _heritageSiteService.clearSearchCache();

    if (mounted) {
      setState(() {
        _isFirstLoad = true;
        _isLoading = true;
        _sites = [];
      });

      Future.delayed(Duration(milliseconds: 100), () {
        if (mounted) {
          _loadAllSites();
        }
      });
    }
  }

  void _onSiteTypeChanged(String? newType) {
    if (newType != null && newType != _selectedSiteType) {
      setState(() {
        _selectedSiteType = newType;

        if (_selectedIndex == 2) {
          // Near Me tab
          _loadNearbySites();
        } else {
          _loadAllSites();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_showLoadingOverlay) {
      return SplashScreen(
        initializationStatus: _loadingMessage,
        loadingProgress: _loadingProgress,
      );
    }

    return Scaffold(
      backgroundColor: HeritageTheme.background,
      body: SafeArea(
        bottom: false, // Important for bottom nav to render correctly
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            // Home screen
            _buildHomeContent(),

            // Regions screen
            RegionalBrowseScreen(initialSiteType: _selectedSiteType),

            // Near Me screen
            _buildNearMeContent(),

            // Favorites screen (placeholder)
            _buildFavoritesContent(),

            // Language screen
            LanguageSettingsScreen(),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        height: 80, // Fixed height for the bottom nav
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 4,
              offset: Offset(0, -1),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(0, Icons.home, 'Home'),
            _buildNavItem(1, Icons.explore, 'Regions'),
            _buildNavItem(2, Icons.near_me, 'Near Me'),
            _buildNavItem(3, Icons.favorite_border, 'Favorites'),
            _buildNavItem(4, Icons.translate, 'Language'),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final bool isSelected = _selectedIndex == index;
    return Expanded(
      child: InkWell(
        onTap: () => _onItemTapped(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected ? HeritageTheme.primary : Colors.grey,
              size: 28,
            ),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? HeritageTheme.primary : Colors.grey,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header - MUCH MORE COMPACT
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Image.asset('assets/icon/icon.png', width: 30, height: 30),
              const SizedBox(width: 12),
              Text(
                'Heritage Spot',
                style: TextStyle(
                  color: HeritageTheme.primary,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Spacer(),
              Icon(Icons.menu, size: 24, color: HeritageTheme.textMedium),
            ],
          ),
        ),

        // Hero banner - REDUCED HEIGHT
        Container(
          height: 150, // Reduced from 200
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFE4A972), // Light copper
                Color(0xFFB07F54), // Darker copper
              ],
            ),
          ),
          child: Stack(
            children: [
              // Simple map icon on the right
              Positioned(
                right: 20,
                bottom: 20,
                child: Icon(
                  Icons.map,
                  size: 80, // Smaller size
                  color: Colors.white.withOpacity(0.4),
                ),
              ),

              // Text content
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Explore Our',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20, // Smaller
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Diverse Heritage',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28, // Smaller
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Heritage Site Types header - MORE COMPACT
        Padding(
          padding: const EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: 8,
          ),
          child: Text(
            'Heritage Site Types',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: HeritageTheme.textDark,
            ),
          ),
        ),

        // Site type filters - SHORTER
        Container(
          height: 46, // Shorter
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 16),
            children: [
              _buildSiteTypeButton('all', 'All Sites', Icons.location_on),
              _buildSiteTypeButton('temple', 'Temples', Icons.temple_hindu),
              _buildSiteTypeButton('mosque', 'Mosques', Icons.mosque),
              _buildSiteTypeButton('church', 'Churches', Icons.church),
              _buildSiteTypeButton('monument', 'Monuments', Icons.castle),
            ],
          ),
        ),

        // Content Area - MORE SPACE FOR CONTENT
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
                      controller: _homeScrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: _sites.length + (_hasMoreItems ? 1 : 0),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      itemBuilder: (context, index) {
                        // Show loading indicator at the end
                        if (index == _sites.length) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16),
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
    );
  }

  Widget _buildSiteTypeButton(String type, String label, IconData icon) {
    final isSelected = _selectedSiteType == type;
    final color =
        type == 'all'
            ? HeritageTheme.primary
            : HeritageTheme.getSiteColor(type);

    return Container(
      margin: EdgeInsets.only(right: 8),
      child: ElevatedButton.icon(
        onPressed: () => _onSiteTypeChanged(type),
        icon: Icon(icon, size: 16), // Smaller icon
        label: Text(label, style: TextStyle(fontSize: 13)), // Smaller text
        style: ElevatedButton.styleFrom(
          backgroundColor: isSelected ? color : Colors.white,
          foregroundColor: isSelected ? Colors.white : color,
          elevation: 0,
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          // More compact padding
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: isSelected ? Colors.transparent : color.withOpacity(0.3),
              width: 1,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNearMeContent() {
    // This is a simple version that triggers the nearby search
    if (!_isLoading && _userLocation == null) {
      // If not loading and no location yet, trigger the location search
      Future.microtask(() => _loadNearbySites());
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header for Near Me
        Container(
          color: Colors.white,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _getLocalizedString('near_me'),
                style: HeritageTheme.headingMedium.copyWith(
                  color: HeritageTheme.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _getLocalizedString('showing_nearby_sites'),
                style: HeritageTheme.bodyMedium.copyWith(
                  color: HeritageTheme.textMedium,
                ),
              ),
            ],
          ),
        ),

        // Site Type Filters
        Container(
          height: 60,
          margin: EdgeInsets.symmetric(vertical: 16),
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 16),
            children: [
              _buildSiteTypeButton('all', 'All Sites', Icons.location_on),
              _buildSiteTypeButton('temple', 'Temples', Icons.temple_hindu),
              _buildSiteTypeButton('mosque', 'Mosques', Icons.mosque),
              _buildSiteTypeButton('church', 'Churches', Icons.church),
              _buildSiteTypeButton('monument', 'Monuments', Icons.castle),
            ],
          ),
        ),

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
                      controller: _nearMeScrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: _sites.length + (_hasMoreItems ? 1 : 0),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      itemBuilder: (context, index) {
                        // Show loading indicator at the end
                        if (index == _sites.length) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16),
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
    );
  }

  Widget _buildFavoritesContent() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.favorite,
            size: 64,
            color: HeritageTheme.secondary.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          Text(
            _getLocalizedString('favorites_coming_soon'),
            style: HeritageTheme.headingSmall,
          ),
          const SizedBox(height: 8),
          Text(
            _getLocalizedString('save_sites_for_later'),
            style: HeritageTheme.bodyMedium.copyWith(
              color: HeritageTheme.textMedium,
            ),
            textAlign: TextAlign.center,
          ),
        ],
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
                ? HeritageTheme.getSiteIcon(_selectedSiteType)
                : Icons.search_off,
            size: 64,
            color: Colors.grey,
          ),
          const SizedBox(height: 16),
          Text(
            _isFirstLoad
                ? _getLocalizedString('explore_heritage')
                : _getLocalizedString('no_sites_found'),
            textAlign: TextAlign.center,
            style: HeritageTheme.bodyLarge.copyWith(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
