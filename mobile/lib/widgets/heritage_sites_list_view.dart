import 'dart:async';
import 'dart:math' show min;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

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

  /// Optional controller so an ancestor (e.g. the tab bar's logo) can drive
  /// this list's scroll position. Owned and disposed by whoever passes it
  /// in; a controller created internally when omitted.
  final ScrollController? scrollController;

  const HeritageSitesListView({
    super.key,
    required this.mode,
    this.header,
    required this.heroTagPrefix,
    this.scrollController,
  });

  @override
  _HeritageSitesListViewState createState() => _HeritageSitesListViewState();
}

class _HeritageSitesListViewState extends State<HeritageSitesListView>
    with LanguageChangeHandlerMixin {
  final _heritageSiteService = HeritageSiteService();
  final _locationService = LocationService();
  final RefreshController _refreshController = RefreshController();
  late final ScrollController _scrollController =
      widget.scrollController ?? ScrollController();

  List<HeritageSite> _sites = [];
  bool _isLoading = true;
  bool _isFirstLoad = true;
  bool _isBackgroundLoading = false;
  Position? _userLocation;
  String _selectedSiteType = 'all';

  // Search
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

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
    if (widget.scrollController == null) {
      _scrollController.dispose();
    }
    _searchController.dispose();
    disposeLanguageHandler();
    super.dispose();
  }

  @override
  void onLanguageChanged(String newLanguageCode) {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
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

  List<HeritageSite> get _filteredSites {
    if (_searchQuery.isEmpty) return _allLoadedSites;
    final q = _searchQuery.toLowerCase();
    return _allLoadedSites.where((s) => s.name.toLowerCase().contains(q)).toList();
  }

  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query.trim();
      final filtered = _filteredSites;
      _sites = filtered.length > _initialPageSize
          ? filtered.sublist(0, _initialPageSize)
          : filtered;
      _hasMoreItems = filtered.length > _initialPageSize;
    });
  }

  void _loadMoreSites() {
    if (_allLoadedSites.isEmpty ||
        _isLoadingMore ||
        _isBackgroundLoading ||
        !_hasMoreItems) {
      return;
    }

    setState(() {
      _isLoadingMore = true;
    });

    final filtered = _filteredSites;
    final currentCount = _sites.length;
    const nextBatchSize = 10;
    final endIndex = min(currentCount + nextBatchSize, filtered.length);

    setState(() {
      _sites = filtered.sublist(0, endIndex);
      _isLoadingMore = false;
      _hasMoreItems = endIndex < filtered.length;
    });
  }

  Future<void> _loadSites() async {
    FocusScope.of(context).unfocus();

    final currentLanguageCode = getCurrentLanguageCode();
    setState(() => _isLoading = true);

    try {
      Position? position;
      List<HeritageSite> sites;

      if (widget.mode == SiteListMode.nearby) {
        // For nearby mode, we need location - use throwOnError to get specific error messages
        try {
          position = await _locationService.getCurrentLocation(
            throwOnError: true,
          );
          _userLocation = position;
        } on LocationServiceNotEnabledException {
          _showError(getLocalizedString('location_service_disabled'));
          return;
        } on LocationPermissionDeniedException catch (e) {
          if (e.message.contains('permanently')) {
            _showError(
              getLocalizedString('location_permission_permanent_denied'),
            );
          } else {
            _showError(getLocalizedString('location_permission_denied'));
          }
          return;
        } on CustomLocationException {
          _showError(getLocalizedString('location_error'));
          return;
        }

        // Get nearby sites
        sites = await _heritageSiteService.getNearbyHeritageSites(
          position!.latitude,
          position.longitude,
          100.0,
          languageCode: currentLanguageCode,
        );
        // Filter by site type_group if needed
        if (_selectedSiteType != 'all') {
          sites = sites
              .where((site) => site.typeGroup == _selectedSiteType)
              .toList();
        }

        final sortedSites = _sortSitesByDistance(sites, position);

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
      } else {
        // Don't block the list on the GPS fix — fetch a fast first page and
        // location concurrently, show the page immediately, then fill in the
        // rest (which needs the full set decoded to sort correctly by
        // distance) in the background.
        final positionFuture = _locationService.getCurrentLocation();
        final firstPage = await _heritageSiteService.getAllSites(
          languageCode: currentLanguageCode,
          siteType: _selectedSiteType != 'all' ? _selectedSiteType : null,
          limit: _initialPageSize,
        );

        if (mounted) {
          setState(() {
            _sites = firstPage;
            _allLoadedSites = firstPage;
            _isFirstLoad = false;
            _isLoading = false;
            _isBackgroundLoading = true;
            _hasMoreItems = true;
          });
        }

        final resolvedPosition = await positionFuture;
        _userLocation = resolvedPosition;

        final allSites = await _heritageSiteService.getAllSites(
          languageCode: currentLanguageCode,
          siteType: _selectedSiteType != 'all' ? _selectedSiteType : null,
        );

        final sortedSites = resolvedPosition != null
            ? _sortSitesByDistance(allSites, resolvedPosition)
            : allSites;

        _allLoadedSites = sortedSites;

        final initialSites = sortedSites.length > _initialPageSize
            ? sortedSites.sublist(0, _initialPageSize)
            : sortedSites;

        if (mounted) {
          setState(() {
            _sites = initialSites;
            _isBackgroundLoading = false;
            _hasMoreItems = sortedSites.length > _initialPageSize;
            _heritageSiteService.cacheSearchResults(sortedSites);
          });
        }
        return;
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
        setState(() {
          _isLoading = false;
          _isBackgroundLoading = false;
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

  void _onSiteTypeChanged(String? newType) {
    if (newType != null && newType != _selectedSiteType) {
      setState(() {
        _selectedSiteType = newType;
      });
      _scrollToTop();
      _loadSites();
    }
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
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

          if (widget.mode == SiteListMode.all)
            Padding(
              padding: const EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: 8,
              ),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                style: HeritageTheme.bodyMedium,
                decoration: InputDecoration(
                  hintText: getLocalizedString('search_sites'),
                  hintStyle: HeritageTheme.bodyMedium.copyWith(
                    color: HeritageTheme.neutral2,
                  ),
                  prefixIcon: const Icon(Icons.search, size: 20,
                      color: HeritageTheme.neutral2),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18,
                              color: HeritageTheme.neutral2),
                          onPressed: () {
                            _searchController.clear();
                            _onSearchChanged('');
                          },
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(
                      vertical: 10, horizontal: 12),
                  filled: true,
                  fillColor: HeritageTheme.tertiaryLight,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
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
