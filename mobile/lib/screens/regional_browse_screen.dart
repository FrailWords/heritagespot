import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:heritage_spot/models/state.dart';
import 'package:provider/provider.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import '../config/dev_config.dart';
import '../models/heritage_site.dart';
import '../models/region.dart'
    as app_region; // Import with alias to avoid conflict
import '../providers/language_provider.dart';
import '../services/heritage_site_service.dart';
import '../services/location_service.dart';
import '../services/network_service.dart';
import '../theme/heritage_theme.dart';
import '../utils/strings.dart';
import '../widgets/heritage_site_card.dart';
import '../widgets/site_card_skeleton.dart';
import 'heritage_site_detail_screen.dart';

enum BrowseMode { regions, states, sites }

class RegionalBrowseScreen extends StatefulWidget {
  final String initialSiteType;

  const RegionalBrowseScreen({Key? key, this.initialSiteType = 'all'})
    : super(key: key);

  @override
  State<RegionalBrowseScreen> createState() => _RegionalBrowseScreenState();
}

class _RegionalBrowseScreenState extends State<RegionalBrowseScreen>
    with AutomaticKeepAliveClientMixin {
  final _heritageSiteService = HeritageSiteService();
  final _locationService = LocationService();
  final _networkService = NetworkService();
  final RefreshController _refreshController = RefreshController();
  bool _isLoading = true;
  List<app_region.Region> _regions = [];
  bool _isOffline = false;

  // Selected region and state for filtering
  String? _selectedRegionId;
  String? _selectedStateId;
  String _selectedSiteType = 'all'; // For filtering by site type

  // Current browse mode (regions, states, or sites)
  BrowseMode _browseMode = BrowseMode.regions;

  // Sites to display
  List<HeritageSite> _displaySites = [];

  // Counts by site type
  Map<String, int> _siteTypeCounts = {};

  // Current region (for UI display)
  app_region.Region? _currentRegion;
  IndianState? _currentState;

  // User location
  Position? _userLocation;

  // Cache for loaded data to prevent repeated loading
  Map<String, List<HeritageSite>> _regionSitesCache = {};
  Map<String, List<HeritageSite>> _stateSitesCache = {};

  final int _initialPageSize = 5;
  bool _isLoadingMore = false;
  bool _hasMoreItems = true;
  final ScrollController _scrollController = ScrollController();
  List<HeritageSite> _allLoadedSites = [];

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _selectedSiteType = widget.initialSiteType;
    _checkConnectivity();
    _loadRegions();
    _tryGetUserLocation();

    // Add scroll listener to detect when we need to load more items
    _scrollController.addListener(_scrollListener);
  }

  void _checkConnectivity() async {
    final isConnected = await _networkService.isConnected();
    setState(() {
      _isOffline = !isConnected;
    });

    // Listen for connectivity changes
    _networkService.connectivityStream.listen((result) {
      final wasOffline = _isOffline;
      final isNowOffline = result == ConnectivityResult.none;

      setState(() {
        _isOffline = isNowOffline;
      });

      // If we just came back online and were in offline mode before,
      // check for updates in the background
      if (wasOffline && !isNowOffline) {
        _checkForUpdatesInBackground();
      }
    });
  }

  Future<void> _checkForUpdatesInBackground() async {
    try {
      final needsUpdate = await _heritageSiteService.needsDataUpdate();
      if (needsUpdate) {
        // Show update indicator
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_getLocalizedString('updating_data')),
              duration: Duration(seconds: 2),
            ),
          );
        }

        // Update data in background
        await _heritageSiteService.loadHeritageSiteDataFromSupabase(
          forceRefresh: true,
        );

        // Clear caches
        setState(() {
          _regionSitesCache.clear();
          _stateSitesCache.clear();
        });

        // Reload current view if needed
        if (_browseMode == BrowseMode.regions) {
          _loadRegions();
        } else if (_browseMode == BrowseMode.states &&
            _selectedRegionId != null) {
          _loadSitesByRegion(_selectedRegionId!);
        } else if (_browseMode == BrowseMode.sites &&
            _selectedStateId != null) {
          _loadSitesByState(_selectedStateId!);
        }
      }
    } catch (e) {
      debugPrint('Error checking for updates: $e');
    }
  }

  Future<void> _tryGetUserLocation() async {
    try {
      if (DevConfig.isDevelopmentMode) {
        _userLocation = DevConfig.devLocation;
      } else {
        _userLocation = await _locationService.getCurrentLocation();
      }
    } catch (e) {
      print('Error getting location: $e');
    }
  }

  Future<void> _loadRegions({bool forceRefresh = false}) async {
    if (!mounted) return;

    if (forceRefresh) {
      _regionSitesCache.clear();
      _stateSitesCache.clear();
    }

    setState(() => _isLoading = true);

    try {
      // First check if data is already loaded in the service
      final dataLoaded = await _heritageSiteService.isDataAlreadyLoaded();
      if (!dataLoaded) {
        // If not loaded, preload essential data (this will happen only once)
        await _heritageSiteService.preloadEssentialData();
      }

      // Now load all regions with better caching
      final regions = await _heritageSiteService.loadRegionalHeritageSiteData();

      // Get counts without type filtering
      await _updateSiteTypeCounts();

      if (mounted) {
        setState(() {
          _regions = regions;
          _isLoading = false;
          _browseMode = BrowseMode.regions;
          _selectedRegionId = null;
          _selectedStateId = null;
          _currentRegion = null;
          _currentState = null;
          _selectedSiteType = widget.initialSiteType;
        });
      }
    } catch (e) {
      print('Error loading regions: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _updateSiteTypeCounts() async {
    try {
      // Get counts for all site types
      final counts = await _heritageSiteService.getSiteTypeCounts(
        regionId: _selectedRegionId,
        stateId: _selectedStateId,
      );

      if (mounted) {
        setState(() {
          _siteTypeCounts = counts;
        });
      }
    } catch (e) {
      print('Error getting site type counts: $e');
    }
  }

  Future<void> _loadSitesByRegion(
    String regionId, {
    bool forceRefresh = false,
  }) async {
    if (forceRefresh && _regionSitesCache.containsKey(regionId)) {
      _regionSitesCache.remove(regionId);
    }

    setState(() {
      _isLoading = true;
      _selectedRegionId = regionId;
      _selectedStateId = null;
      _currentRegion = _regions.firstWhere((r) => r.id == regionId);
      _currentState = null;
      _browseMode = BrowseMode.states;
      _selectedSiteType = 'all';
    });

    try {
      // Initialize counts manually
      Map<String, int> typeCounts = {
        'all': 0,
        'temple': 0,
        'mosque': 0,
        'church': 0,
        'monument': 0,
      };

      // Calculate counts directly from region data without loading all site details
      if (_currentRegion != null) {
        for (final state in _currentRegion!.states) {
          // Add to total count
          typeCounts['all'] = (typeCounts['all'] ?? 0) + state.siteIds.length;

          // Count by type using the siteTypes map
          for (final siteId in state.siteIds) {
            final siteType = state.siteTypes[siteId] ?? 'unknown';
            typeCounts[siteType] = (typeCounts[siteType] ?? 0) + 1;
          }
        }
      }

      if (mounted) {
        setState(() {
          _siteTypeCounts = typeCounts;
          _displaySites = []; // Clear site display since we're showing states
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading region data: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // Scroll listener to detect when we need to load more items
  void _scrollListener() {
    if (_browseMode != BrowseMode.sites) return;

    if (_scrollController.position.extentAfter < 500 &&
        !_isLoadingMore &&
        _hasMoreItems) {
      _loadMoreSites();
    }
  }

  @override
  void dispose() {
    _refreshController.dispose();
    _scrollController.removeListener(_scrollListener);
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    try {
      if (_browseMode == BrowseMode.regions) {
        await _loadRegions(forceRefresh: true);
      } else if (_browseMode == BrowseMode.states &&
          _selectedRegionId != null) {
        await _loadSitesByRegion(_selectedRegionId!, forceRefresh: true);
      } else if (_browseMode == BrowseMode.sites && _selectedStateId != null) {
        await _loadSitesByState(_selectedStateId!, forceRefresh: true);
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

    // Calculate how many more items to load
    final currentCount = _displaySites.length;
    final nextBatchSize = 10; // Load 10 more items at a time
    final endIndex = currentCount + nextBatchSize;

    // Check if we have more items to load
    if (endIndex >= _allLoadedSites.length) {
      // No more items
      setState(() {
        _displaySites = _allLoadedSites;
        _isLoadingMore = false;
        _hasMoreItems = false;
      });
    } else {
      // Load the next batch
      setState(() {
        _displaySites = _allLoadedSites.sublist(0, endIndex);
        _isLoadingMore = false;
      });
    }

    // Small delay to prevent too frequent updates
    Future.delayed(Duration(milliseconds: 100), () {
      setState(() {
        _isLoadingMore = false;
      });
    });
  }

  Future<void> _loadSitesByState(
    String stateId, {
    bool forceRefresh = false,
  }) async {
    if (forceRefresh) {
      final allSitesCacheKey = "${stateId}_all";
      final filteredCacheKey = "${stateId}_${_selectedSiteType}";
      _stateSitesCache.remove(allSitesCacheKey);
      _stateSitesCache.remove(filteredCacheKey);
    }

    setState(() {
      _isLoading = true;
      _selectedStateId = stateId;
      // Find the current state for display purposes
      if (_currentRegion != null) {
        _currentState = _currentRegion!.getStateById(stateId);
      }
      _browseMode = BrowseMode.sites;

      // IMPORTANT: Reset the site type counts to show zeros while loading
      _siteTypeCounts = {
        'all': 0,
        'temple': 0,
        'mosque': 0,
        'church': 0,
        'monument': 0
      };
    });

    try {
      // Check if we already have these sites cached
      final cacheKey = "${stateId}_${_selectedSiteType}";
      final allSitesCacheKey = "${stateId}_all";

      List<HeritageSite> allSites = [];

      // First get all sites to calculate counts correctly
      if (_stateSitesCache.containsKey(allSitesCacheKey)) {
        debugPrint('Using cached all sites for state: $stateId');
        allSites = _stateSitesCache[allSitesCacheKey]!;
      } else {
        final languageProvider = Provider.of<LanguageProvider>(
          context,
          listen: false,
        );
        final languageCode = languageProvider.currentLanguage?.code;

        // Load all sites for this state
        allSites = await _heritageSiteService.getSitesByState(
          stateId,
          languageCode: languageCode,
        );

        // Cache all sites
        _stateSitesCache[allSitesCacheKey] = allSites;
      }

      // Calculate site type counts manually
      Map<String, int> typeCounts = {
        'all': 0,
        'temple': 0,
        'mosque': 0,
        'church': 0,
        'monument': 0
      };

      for (final site in allSites) {
        typeCounts['all'] = (typeCounts['all'] ?? 0) + 1;
        typeCounts[site.type] = (typeCounts[site.type] ?? 0) + 1;
      }

      // Now get filtered sites if needed
      List<HeritageSite> filteredSites = [];

      if (_selectedSiteType == 'all') {
        filteredSites = allSites;
      } else {
        // Check if we have the filtered sites cached
        if (_stateSitesCache.containsKey(cacheKey)) {
          debugPrint('Using cached filtered sites for state: $cacheKey');
          filteredSites = _stateSitesCache[cacheKey]!;
        } else {
          // Filter sites by type
          filteredSites =
              allSites.where((site) => site.type == _selectedSiteType).toList();
          _stateSitesCache[cacheKey] = filteredSites;
        }
      }

      // Sort by distance if user location is available
      final sortedSites = _sortSitesByDistance(filteredSites, _userLocation);

      // Store all loaded sites
      _allLoadedSites = sortedSites;

      // Only display the initial batch for immediate response
      final initialSites =
          sortedSites.length > _initialPageSize
              ? sortedSites.sublist(0, _initialPageSize)
              : sortedSites;

      // Set hasMoreItems flag
      final hasMore = sortedSites.length > _initialPageSize;

      // Update the state with our manually calculated counts and initial sites
      if (mounted) {
        setState(() {
          _siteTypeCounts = typeCounts;
          _displaySites = initialSites;
          _isLoading = false;
          _hasMoreItems = hasMore;
        });
      }
    } catch (e) {
      print('Error loading sites by state: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // Handle back navigation based on current browse mode
  void _handleBackNavigation() {
    switch (_browseMode) {
      case BrowseMode.regions:
        // Already at the top level, do nothing or pop the screen
        Navigator.of(context).pop();
        break;
      case BrowseMode.states:
        // Go back to regions view
        setState(() {
          _selectedRegionId = null;
          _currentRegion = null;
          _browseMode = BrowseMode.regions;
          _displaySites = [];
          // Reset site type to 'all' when going back to regions
          _selectedSiteType = 'all';
        });
        _updateSiteTypeCounts();
        break;
      case BrowseMode.sites:
        // Go back to states view
        setState(() {
          _selectedStateId = null;
          _currentState = null;
          _browseMode = BrowseMode.states;
          // Reset site type to 'all' when going back to states view
          _selectedSiteType = 'all';
        });
        // Reload the region's sites
        if (_selectedRegionId != null) {
          _loadSitesByRegion(_selectedRegionId!);
        }
        break;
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

  // Handle site type selection change
  void _onSiteTypeChanged(String? newType) {
    if (newType != null && newType != _selectedSiteType) {
      setState(() {
        _selectedSiteType = newType;

        // Only apply filter in sites mode
        if (_browseMode == BrowseMode.sites) {
          _isLoading = true;
        }
      });

      // If in sites mode with state selected, filter the existing sites
      if (_browseMode == BrowseMode.sites && _selectedStateId != null) {
        _loadSitesByState(_selectedStateId!);
      }
    }
  }

  Widget _buildSiteTypeSelector() {
    return Container(
      height: 40,
      padding: EdgeInsets.symmetric(horizontal: 8),
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _buildSiteTypeChip(
            'all',
            'all_sites',
            Icons.location_on,
            _siteTypeCounts['all'] ?? 0,
            false,
          ),
          _buildSiteTypeChip(
            'temple',
            'temples',
            Icons.temple_hindu,
            _siteTypeCounts['temple'] ?? 0,
            _siteTypeCounts['temple'] == 0,
          ),
          _buildSiteTypeChip(
            'mosque',
            'mosques',
            Icons.mosque,
            _siteTypeCounts['mosque'] ?? 0,
            _siteTypeCounts['mosque'] == 0,
          ),
          _buildSiteTypeChip(
            'church',
            'churches',
            Icons.church,
            _siteTypeCounts['church'] ?? 0,
            _siteTypeCounts['church'] == 0,
          ),
          _buildSiteTypeChip(
            'monument',
            'monuments',
            Icons.castle,
            _siteTypeCounts['monument'] ?? 0,
            _siteTypeCounts['monument'] == 0,
          ),
        ],
      ),
    );
  }

  Widget _buildSiteTypeChip(
    String type,
    String labelKey,
    IconData icon,
    int count,
    bool disabled,
  ) {
    final isSelected = _selectedSiteType == type;
    final color =
        type == 'all'
            ? HeritageTheme.primary
            : HeritageTheme.getSiteColor(type);

    return Padding(
      padding: const EdgeInsets.only(right: 8.0),
      child: FilterChip(
        label: Text('${_getLocalizedString(labelKey)} (${count})'),
        selected: isSelected,
        onSelected: disabled ? null : (_) => _onSiteTypeChanged(type),
        backgroundColor: color.withOpacity(0.1),
        selectedColor: color.withOpacity(0.3),
        checkmarkColor: color,
        labelStyle: TextStyle(
          color: isSelected ? color : HeritageTheme.textMedium,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
        avatar: Icon(
          icon,
          color:
              isSelected
                  ? color
                  : disabled
                  ? Colors.grey.withOpacity(0.3)
                  : HeritageTheme.textLight,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    // Get current language
    final languageProvider = Provider.of<LanguageProvider>(context);

    // Custom app bar title
    final appBarTitle =
        _browseMode == BrowseMode.regions
            ? _getLocalizedString('browse_by_region')
            : _browseMode == BrowseMode.states && _currentRegion != null
            ? _currentRegion!.getLocalizedName(context, languageProvider)
            : _browseMode == BrowseMode.sites && _currentState != null
            ? _currentState!.getLocalizedName(context, languageProvider)
            : _getLocalizedString('browse_by_region');

    return Scaffold(
      backgroundColor: HeritageTheme.background,
      appBar: AppBar(
        title: Text(appBarTitle),
        elevation: 0,
        leading:
            _browseMode != BrowseMode.regions
                ? IconButton(
                  icon: Icon(Icons.arrow_back),
                  onPressed: _handleBackNavigation,
                )
                : null, // Use default back button for regions view
      ),
      body: SmartRefresher(
        controller: _refreshController,
        onRefresh: _onRefresh,
        child: Column(
          children: [
            // Offline indicator
            if (_isOffline)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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

            // Only show site type filters when in sites view
            if (_browseMode == BrowseMode.sites) _buildSiteTypeSelector(),

            // Main content based on browse mode
            Expanded(
              child:
                  _isLoading && _displaySites.isEmpty
                      ? _buildLoadingState()
                      : _browseMode == BrowseMode.regions
                      ? _buildRegionGrid()
                      : _browseMode == BrowseMode.states
                      ? _buildStateGrid()
                      : _displaySites.isEmpty && !_isLoading
                      ? _buildEmptyState()
                      : _buildSiteList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: HeritageTheme.primary),
          const SizedBox(height: 16),
          Text(_getLocalizedString('loading'), style: HeritageTheme.bodyMedium),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    IconData iconData =
        _selectedSiteType == 'all'
            ? Icons.location_off
            : HeritageTheme.getSiteIcon(_selectedSiteType);

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(iconData, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          Text(
            _getLocalizedString('no_sites_found'),
            style: HeritageTheme.headingMedium.copyWith(color: Colors.grey),
          ),
          const SizedBox(height: 8),
          Text(
            _getLocalizedString('try_different_filter'),
            style: HeritageTheme.bodyMedium.copyWith(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  // Build grid of regions (top level)
  Widget _buildRegionGrid() {
    final languageProvider = Provider.of<LanguageProvider>(context);

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 1.2,
      ),
      itemCount: _regions.length,
      itemBuilder: (context, index) {
        final region = _regions[index];

        // Calculate totalSites based on all sites
        int totalSites = region.states.fold(
          0,
          (sum, state) => sum + state.siteIds.length,
        );

        return InkWell(
          onTap: () => _loadSitesByRegion(region.id),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: region.color.withOpacity(0.1),
              border: Border.all(
                color: region.color.withOpacity(0.3),
                width: 2,
              ),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(region.icon, size: 40, color: region.color),
                const SizedBox(height: 8),
                Flexible(
                  child: Text(
                    region.getLocalizedName(context, languageProvider),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: region.color,
                    ),
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                  ),
                ),
                const SizedBox(height: 4),
                Flexible(
                  child: Text(
                    '$totalSites ${_getLocalizedString('sites')}',
                    style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Build grid of states (second level)
  Widget _buildStateGrid() {
    if (_currentRegion == null) return const SizedBox.shrink();

    final languageProvider = Provider.of<LanguageProvider>(context);
    final states = _currentRegion!.states;

    // Filter out states with no sites
    final validStates =
        states.where((state) => state.siteIds.isNotEmpty).toList();

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 1.2,
      ),
      itemCount: validStates.length,
      itemBuilder: (context, index) {
        final state = validStates[index];

        // Count of all sites in this state
        int siteCount = state.siteIds.length;

        return InkWell(
          onTap: () => _loadSitesByState(state.id),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: _currentRegion!.color.withOpacity(0.1),
              border: Border.all(
                color: _currentRegion!.color.withOpacity(0.3),
                width: 2,
              ),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.place, size: 32, color: _currentRegion!.color),
                const SizedBox(height: 4),
                Expanded(
                  child: Text(
                    state.getLocalizedName(context, languageProvider),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: _currentRegion!.color,
                    ),
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$siteCount ${_getLocalizedString('sites')}',
                  style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSiteList() {
    if (_isLoading && _displaySites.isEmpty) {
      return ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 5,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: SiteCardSkeleton(),
          );
        },
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: _displaySites.length + (_hasMoreItems ? 1 : 0),
      // +1 for loading indicator
      itemBuilder: (context, index) {
        // If we've reached the end and have more items, show a loading indicator
        if (index == _displaySites.length) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Center(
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
                      (context) =>
                          HeritageSiteDetailScreen(site: _displaySites[index]),
                ),
              );
            },
            child: HeritageSiteCard(
              site: _displaySites[index],
              userLocation: _userLocation,
              showDistance: _userLocation != null,
            ),
          ),
        );
      },
    );
  }

  String _getLocalizedString(String key) {
    final languageCode =
        Provider.of<LanguageProvider>(
          context,
          listen: false,
        ).currentLanguage?.code ??
        'eng_Latn';
    return AppStrings.get(key, languageCode);
  }
}
