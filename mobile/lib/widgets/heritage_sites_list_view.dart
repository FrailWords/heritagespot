import 'dart:async';
import 'dart:math' show min;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import '../config/dev_config.dart';
import '../mixins/language_change_handler_mixin.dart';
import '../models/heritage_site.dart';
import '../screens/heritage_site_detail_screen.dart';
import '../services/heritage_site_service.dart';
import '../services/location_service.dart';
import '../theme/heritage_theme.dart';
import '../widgets/heritage_site_card.dart';
import '../widgets/site_card_skeleton.dart';
import '../widgets/site_type/site_type_selector.dart';

enum SiteListMode { all, nearby }

class HeritageSitesListView extends StatefulWidget {
  final SiteListMode mode;
  final Widget? header;
  final String heroTagPrefix;

  const HeritageSitesListView({
    super.key,
    required this.mode,
    this.header,
    required this.heroTagPrefix,
  });

  @override
  _HeritageSitesListViewState createState() => _HeritageSitesListViewState();
}

class _HeritageSitesListViewState extends State<HeritageSitesListView>
    with LanguageChangeHandlerMixin {
  final _heritageSiteService = HeritageSiteService();
  final _locationService = LocationService();
  final RefreshController _refreshController = RefreshController();
  final ScrollController _scrollController = ScrollController();

  List<HeritageSite> _sites = [];
  bool _isLoading = true;
  bool _isFirstLoad = true;
  Position? _userLocation;
  String _selectedSiteType = 'all';

  // Pagination
  final int _initialPageSize = 5;
  bool _isLoadingMore = false;
  bool _hasMoreItems = true;
  List<HeritageSite> _allLoadedSites = [];

  @override
  void initState() {
    super.initState();
    _setupScrollListener();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    initializeLanguageHandler();

    if (_sites.isEmpty) {
      _loadSites();
    }
  }

  @override
  void dispose() {
    _refreshController.dispose();
    _scrollController.dispose();
    disposeLanguageHandler();
    super.dispose();
  }

  @override
  void onLanguageChanged(String newLanguageCode) {
    setState(() {
      _isFirstLoad = true;
      _isLoading = true;
      _sites = [];
    });
    _loadSites();
  }

  void _setupScrollListener() {
    _scrollController.addListener(() {
      if (_scrollController.hasClients &&
          _scrollController.position.extentAfter < 500 &&
          !_isLoadingMore &&
          _hasMoreItems) {
        _loadMoreSites();
      }
    });
  }

  Future<void> _onRefresh() async {
    try {
      _heritageSiteService.clearSearchCache();
      await _loadSites();
      _refreshController.refreshCompleted();
    } catch (e) {
      _refreshController.refreshFailed();
      print(
        '${widget.mode == SiteListMode.nearby ? "Near me" : "Home"} tab refresh error: $e',
      );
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

  Future<void> _loadSites() async {
    FocusScope.of(context).unfocus();

    final currentLanguageCode = getCurrentLanguageCode();

    setState(() => _isLoading = true);

    try {
      Position? position;
      List<HeritageSite> sites;

      // Get location based on mode
      if (widget.mode == SiteListMode.nearby) {
        // For nearby mode, we need explicit location handling like the original
        if (DevConfig.isDevelopmentMode) {
          position = DevConfig.devLocation;
        } else {
          bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
          if (!serviceEnabled) {
            _showError(getLocalizedString('location_service_disabled'));
            return;
          }

          LocationPermission permission = await Geolocator.checkPermission();
          if (permission == LocationPermission.denied) {
            permission = await Geolocator.requestPermission();
            if (permission == LocationPermission.denied) {
              _showError(getLocalizedString('location_permission_denied'));
              return;
            }
          }

          if (permission == LocationPermission.deniedForever) {
            _showError(
              getLocalizedString('location_permission_permanent_denied'),
            );
            return;
          }

          position = await Geolocator.getCurrentPosition(
            locationSettings: LocationSettings(
              accuracy: LocationAccuracy.low,
              timeLimit: const Duration(seconds: 10),
            ),
          );
        }
        _userLocation = position;

        // Get nearby sites
        sites = await _heritageSiteService.getNearbyHeritageSites(
          position.latitude,
          position.longitude,
          100.0,
          languageCode: currentLanguageCode,
        );
      } else {
        // For all sites mode, use the location service (can handle failures gracefully)
        if (DevConfig.isDevelopmentMode) {
          position = DevConfig.devLocation;
        } else {
          try {
            position = await _locationService.getCurrentLocation();
          } catch (e) {
            print('Location error (non-critical): $e');
          }
        }
        _userLocation = position;

        sites = await _heritageSiteService.getAllSites(
          languageCode: currentLanguageCode,
          siteType: _selectedSiteType != 'all' ? _selectedSiteType : null,
        );
      }

      // Filter by site type if needed
      if (_selectedSiteType != 'all') {
        sites = sites.where((site) => site.type == _selectedSiteType).toList();
      }

      // Sort by distance if we have location
      final sortedSites =
          position != null ? _sortSitesByDistance(sites, position) : sites;

      _allLoadedSites = sortedSites;

      final initialSites =
          sortedSites.length > _initialPageSize
              ? sortedSites.sublist(0, _initialPageSize)
              : sortedSites;

      if (mounted) {
        setState(() {
          _sites = initialSites;
          _isFirstLoad = false;
          _hasMoreItems = sortedSites.length > _initialPageSize;
          _heritageSiteService.cacheSearchResults(sortedSites);
        });
      }
    } catch (e) {
      if (mounted) {
        final errorMessage =
            widget.mode == SiteListMode.nearby
                ? '${getLocalizedString('location_error')}: ${e.toString()}'
                : getLocalizedString('error_loading');
        _showError(errorMessage);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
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

  void _onSiteTypeChanged(String? newType) {
    if (newType != null && newType != _selectedSiteType) {
      setState(() {
        _selectedSiteType = newType;
      });
      _loadSites();
    }
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Custom header if provided
          if (widget.header != null) widget.header!,

          // Site type selector (only show for 'all' mode or when we have sites)
          if (widget.mode == SiteListMode.all)
            Padding(
              padding: const EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: 8,
              ),
              child: Text(
                getLocalizedString("browse_by_type"),
                style: HeritageTheme.headingSmall,
              ),
            ),

          SiteTypeSelector(
            selectedSiteType: _selectedSiteType,
            onSiteTypeChanged: _onSiteTypeChanged,
            siteTypeCounts: {},
            getLocalizedString: getLocalizedString,
            showCounts: false,
            isDisabled: _sites.isEmpty && !_isLoading,
            margin:
                widget.mode == SiteListMode.nearby
                    ? EdgeInsets.symmetric(vertical: 16)
                    : EdgeInsets.zero,
          ),

          // Content Area
          Expanded(
            child: SmartRefresher(
              controller: _refreshController,
              onRefresh: _onRefresh,
              child:
                  _isLoading
                      ? _buildLoadingState()
                      : _sites.isEmpty
                      ? _buildEmptyState()
                      : _buildSitesList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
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

  Widget _buildSitesList() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: _sites.length + (_hasMoreItems ? 1 : 0),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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

        final site = _sites[index];
        final heroTag = 'site_image_${site.id}_${widget.heroTagPrefix}';

        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: HeritageSiteCard(
            site: site,
            userLocation: _userLocation,
            showDistance: true,
            heroTag: heroTag,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder:
                      (context) => HeritageSiteDetailScreen(
                        site: site,
                        heroTag: heroTag,
                      ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    final isNearbyMode = widget.mode == SiteListMode.nearby;

    return Center(
      child: Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border:
              isNearbyMode
                  ? Border.all(
                    color: HeritageTheme.neutral1.withOpacity(0.2),
                    width: 1,
                  )
                  : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_getEmptyStateIcon(), size: 64, color: HeritageTheme.neutral2),
            const SizedBox(height: 16),
            Text(
              _getEmptyStateTitle(),
              textAlign: TextAlign.center,
              style: HeritageTheme.bodyLarge.copyWith(
                color: HeritageTheme.neutral2,
                fontWeight: isNearbyMode ? FontWeight.w600 : null,
              ),
            ),
            if (isNearbyMode) ...[
              const SizedBox(height: 8),
              Text(
                getLocalizedString('try_expanding_search'),
                textAlign: TextAlign.center,
                style: HeritageTheme.bodyMedium.copyWith(
                  color: HeritageTheme.neutral2.withOpacity(0.8),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  IconData _getEmptyStateIcon() {
    if (widget.mode == SiteListMode.nearby) {
      return _isFirstLoad ? Icons.near_me : Icons.location_off_outlined;
    } else {
      return _isFirstLoad
          ? HeritageTheme.getSiteIcon(_selectedSiteType)
          : Icons.search_off;
    }
  }

  String _getEmptyStateTitle() {
    if (widget.mode == SiteListMode.nearby) {
      return getLocalizedString('no_sites_nearby');
    } else {
      return _isFirstLoad
          ? getLocalizedString('explore_heritage')
          : getLocalizedString('no_sites_found');
    }
  }
}
