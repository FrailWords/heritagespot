import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:heritage_spot/models/state.dart';
import 'package:provider/provider.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import '../config/dev_config.dart';
import '../models/heritage_site.dart';
import '../models/region.dart' as app_region;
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
  String _selectedSiteType = 'all';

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

  // Cache for loaded data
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
    _scrollController.addListener(_scrollListener);
  }

  void _checkConnectivity() async {
    final isConnected = await _networkService.isConnected();
    setState(() {
      _isOffline = !isConnected;
    });

    _networkService.connectivityStream.listen((result) {
      final wasOffline = _isOffline;
      final isNowOffline = result == ConnectivityResult.none;

      setState(() {
        _isOffline = isNowOffline;
      });

      if (wasOffline && !isNowOffline) {
        _checkForUpdatesInBackground();
      }
    });
  }

  Future<void> _checkForUpdatesInBackground() async {
    try {
      final needsUpdate = await _heritageSiteService.needsDataUpdate();
      if (needsUpdate) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_getLocalizedString('updating_data')),
              duration: Duration(seconds: 2),
              backgroundColor: HeritageTheme.primary,
            ),
          );
        }

        await _heritageSiteService.loadHeritageSiteDataFromSupabase(
          forceRefresh: true,
        );

        setState(() {
          _regionSitesCache.clear();
          _stateSitesCache.clear();
        });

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
      final dataLoaded = await _heritageSiteService.isDataAlreadyLoaded();
      if (!dataLoaded) {
        await _heritageSiteService.preloadEssentialData();
      }

      final regions = await _heritageSiteService.loadRegionalHeritageSiteData();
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
      Map<String, int> typeCounts = {
        'all': 0,
        'temple': 0,
        'mosque': 0,
        'church': 0,
        'monument': 0,
      };

      if (_currentRegion != null) {
        for (final state in _currentRegion!.states) {
          typeCounts['all'] = (typeCounts['all'] ?? 0) + state.siteIds.length;

          for (final siteId in state.siteIds) {
            final siteType = state.siteTypes[siteId] ?? 'unknown';
            typeCounts[siteType] = (typeCounts[siteType] ?? 0) + 1;
          }
        }
      }

      if (mounted) {
        setState(() {
          _siteTypeCounts = typeCounts;
          _displaySites = [];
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

    final currentCount = _displaySites.length;
    final nextBatchSize = 10;
    final endIndex = currentCount + nextBatchSize;

    if (endIndex >= _allLoadedSites.length) {
      setState(() {
        _displaySites = _allLoadedSites;
        _isLoadingMore = false;
        _hasMoreItems = false;
      });
    } else {
      setState(() {
        _displaySites = _allLoadedSites.sublist(0, endIndex);
        _isLoadingMore = false;
      });
    }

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
      if (_currentRegion != null) {
        _currentState = _currentRegion!.getStateById(stateId);
      }
      _browseMode = BrowseMode.sites;

      _siteTypeCounts = {
        'all': 0,
        'temple': 0,
        'mosque': 0,
        'church': 0,
        'monument': 0,
      };
    });

    try {
      final cacheKey = "${stateId}_${_selectedSiteType}";
      final allSitesCacheKey = "${stateId}_all";

      List<HeritageSite> allSites = [];

      if (_stateSitesCache.containsKey(allSitesCacheKey)) {
        debugPrint('Using cached all sites for state: $stateId');
        allSites = _stateSitesCache[allSitesCacheKey]!;
      } else {
        final languageProvider = Provider.of<LanguageProvider>(
          context,
          listen: false,
        );
        final languageCode = languageProvider.currentLanguage?.code;

        allSites = await _heritageSiteService.getSitesByState(
          stateId,
          languageCode: languageCode,
        );

        _stateSitesCache[allSitesCacheKey] = allSites;
      }

      Map<String, int> typeCounts = {
        'all': 0,
        'temple': 0,
        'mosque': 0,
        'church': 0,
        'monument': 0,
      };

      for (final site in allSites) {
        typeCounts['all'] = (typeCounts['all'] ?? 0) + 1;
        typeCounts[site.type] = (typeCounts[site.type] ?? 0) + 1;
      }

      List<HeritageSite> filteredSites = [];

      if (_selectedSiteType == 'all') {
        filteredSites = allSites;
      } else {
        if (_stateSitesCache.containsKey(cacheKey)) {
          debugPrint('Using cached filtered sites for state: $cacheKey');
          filteredSites = _stateSitesCache[cacheKey]!;
        } else {
          filteredSites =
              allSites.where((site) => site.type == _selectedSiteType).toList();
          _stateSitesCache[cacheKey] = filteredSites;
        }
      }

      final sortedSites = _sortSitesByDistance(filteredSites, _userLocation);
      _allLoadedSites = sortedSites;

      final initialSites =
          sortedSites.length > _initialPageSize
              ? sortedSites.sublist(0, _initialPageSize)
              : sortedSites;

      final hasMore = sortedSites.length > _initialPageSize;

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

  void _handleBackNavigation() {
    switch (_browseMode) {
      case BrowseMode.regions:
        Navigator.of(context).pop();
        break;
      case BrowseMode.states:
        setState(() {
          _selectedRegionId = null;
          _currentRegion = null;
          _browseMode = BrowseMode.regions;
          _displaySites = [];
          _selectedSiteType = 'all';
        });
        _updateSiteTypeCounts();
        break;
      case BrowseMode.sites:
        setState(() {
          _selectedStateId = null;
          _currentState = null;
          _browseMode = BrowseMode.states;
          _selectedSiteType = 'all';
        });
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

  void _onSiteTypeChanged(String? newType) {
    if (newType != null && newType != _selectedSiteType) {
      setState(() {
        _selectedSiteType = newType;

        if (_browseMode == BrowseMode.sites) {
          _isLoading = true;
        }
      });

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
    // CORRECTED: Use uniform brown color for all site types
    final color = HeritageTheme.secondary;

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
          color: isSelected ? color : HeritageTheme.neutral2,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
        avatar: Icon(
          icon,
          color:
              isSelected
                  ? color
                  : disabled
                  ? HeritageTheme.neutral2.withOpacity(0.3)
                  : HeritageTheme.neutral2,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final languageProvider = Provider.of<LanguageProvider>(context);

    final appBarTitle =
        _browseMode == BrowseMode.regions
            ? _getLocalizedString('browse_by_region')
            : _browseMode == BrowseMode.states && _currentRegion != null
            ? _currentRegion!.getLocalizedName(context, languageProvider)
            : _browseMode == BrowseMode.sites && _currentState != null
            ? _currentState!.getLocalizedName(context, languageProvider)
            : _getLocalizedString('browse_by_region');

    return Scaffold(
      backgroundColor: Colors.white, // White background
      appBar: AppBar(
        title: Text(
          appBarTitle,
          style: HeritageTheme.headingMedium.copyWith(
            color: HeritageTheme.secondary, // Brown title
          ),
        ),
        elevation: 0,
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: HeritageTheme.neutral1),
        leading:
            _browseMode != BrowseMode.regions
                ? IconButton(
                  icon: Icon(Icons.arrow_back, color: HeritageTheme.neutral1),
                  onPressed: _handleBackNavigation,
                )
                : null,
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
                  color: HeritageTheme.tertiaryLight, // Light cream background
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: HeritageTheme.tertiary.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.wifi_off,
                      color: HeritageTheme.secondary, // Brown icon
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _getLocalizedString('offline_mode'),
                        style: HeritageTheme.bodyMedium.copyWith(
                          color: HeritageTheme.secondary, // Brown text
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Site type filters
            if (_browseMode == BrowseMode.sites) _buildSiteTypeSelector(),

            // Main content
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
          Text(
            _getLocalizedString('loading'),
            style: HeritageTheme.bodyMedium.copyWith(
              color: HeritageTheme.neutral2,
            ),
          ),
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
          Icon(iconData, size: 64, color: HeritageTheme.neutral2),
          const SizedBox(height: 16),
          Text(
            _getLocalizedString('no_sites_found'),
            style: HeritageTheme.headingMedium.copyWith(
              color: HeritageTheme.neutral2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _getLocalizedString('try_different_filter'),
            style: HeritageTheme.bodyMedium.copyWith(
              color: HeritageTheme.neutral2,
            ),
          ),
        ],
      ),
    );
  }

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
              color: HeritageTheme.tertiaryLight, // Light cream background
              border: Border.all(
                color: HeritageTheme.tertiary.withOpacity(0.3),
                width: 1,
              ),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.place,
                  size: 40,
                  color: HeritageTheme.secondary,
                ), // Brown icon
                const SizedBox(height: 8),
                Flexible(
                  child: Text(
                    region.getLocalizedName(context, languageProvider),
                    style: HeritageTheme.labelMedium.copyWith(
                      color: HeritageTheme.secondary, // Brown text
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
                    style: HeritageTheme.bodySmall.copyWith(
                      color: HeritageTheme.neutral2, // Dark text
                    ),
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

  Widget _buildStateGrid() {
    if (_currentRegion == null) return const SizedBox.shrink();

    final languageProvider = Provider.of<LanguageProvider>(context);
    final states = _currentRegion!.states;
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
        int siteCount = state.siteIds.length;

        return InkWell(
          onTap: () => _loadSitesByState(state.id),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: HeritageTheme.tertiaryLight, // Light cream background
              border: Border.all(
                color: HeritageTheme.tertiary.withOpacity(0.3),
                width: 1,
              ),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.place,
                  size: 32,
                  color: HeritageTheme.secondary,
                ), // Brown icon
                const SizedBox(height: 4),
                Expanded(
                  child: Text(
                    state.getLocalizedName(context, languageProvider),
                    style: HeritageTheme.labelMedium.copyWith(
                      color: HeritageTheme.secondary, // Brown text
                    ),
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$siteCount ${_getLocalizedString('sites')}',
                  style: HeritageTheme.bodySmall.copyWith(
                    color: HeritageTheme.neutral2, // Dark text
                  ),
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
      itemBuilder: (context, index) {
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
