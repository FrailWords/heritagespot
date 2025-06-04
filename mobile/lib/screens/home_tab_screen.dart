import 'dart:async';
import 'dart:math' show min;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import '../config/dev_config.dart';
import '../models/heritage_site.dart';
import '../providers/language_provider.dart';
import '../screens/heritage_site_detail_screen.dart';
import '../services/heritage_site_service.dart';
import '../services/location_service.dart';
import '../theme/heritage_theme.dart';
import '../utils/strings.dart';
import '../widgets/heritage_site_card.dart';
import '../widgets/site_card_skeleton.dart';

class HomeTabScreen extends StatefulWidget {
  @override
  _HomeTabScreenState createState() => _HomeTabScreenState();
}

class _HomeTabScreenState extends State<HomeTabScreen> {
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

  // Provider reference
  LanguageProvider? _languageProvider;

  @override
  void initState() {
    super.initState();
    _setupScrollListener();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Only initialize once to prevent multiple listeners
    if (_languageProvider == null) {
      _languageProvider = Provider.of<LanguageProvider>(context, listen: false);
      _languageProvider?.addLanguageChangeListener(_onLanguageChanged);
      _loadAllSites();
    }
  }

  @override
  void dispose() {
    _refreshController.dispose();
    _scrollController.dispose();
    _languageProvider?.removeLanguageChangeListener(_onLanguageChanged);
    super.dispose();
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
      await _loadAllSites();
      _refreshController.refreshCompleted();
    } catch (e) {
      _refreshController.refreshFailed();
      print('Home tab refresh error: $e');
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
      _loadAllSites();
    }
  }

  void _onLanguageChanged() {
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

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Heritage Site Types header (removed logo header)
          Padding(
            padding: const EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: 8,
            ),
            child: Text(
              'Heritage Site Types',
              style: HeritageTheme.headingSmall,
            ),
          ),

          // Site type filters
          Container(
            height: 46,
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
    );
  }

  Widget _buildSiteTypeButton(String type, String label, IconData icon) {
    final isSelected = _selectedSiteType == type;

    return Container(
      margin: EdgeInsets.only(right: 8),
      child: ElevatedButton.icon(
        onPressed: () => _onSiteTypeChanged(type),
        icon: Icon(icon, size: 16),
        label: Text(label, style: HeritageTheme.labelSmall),
        style: ElevatedButton.styleFrom(
          backgroundColor: isSelected ? HeritageTheme.tertiary : Colors.white,
          foregroundColor:
              isSelected ? HeritageTheme.neutral1 : HeritageTheme.neutral2,
          elevation: 0,
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color:
                  isSelected
                      ? Colors.transparent
                      : HeritageTheme.tertiary.withOpacity(0.3),
              width: 1,
            ),
          ),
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
                ? HeritageTheme.getSiteIcon(_selectedSiteType)
                : Icons.search_off,
            size: 64,
            color: HeritageTheme.neutral2,
          ),
          const SizedBox(height: 16),
          Text(
            _isFirstLoad
                ? _getLocalizedString('explore_heritage')
                : _getLocalizedString('no_sites_found'),
            textAlign: TextAlign.center,
            style: HeritageTheme.bodyLarge.copyWith(
              color: HeritageTheme.neutral2,
            ),
          ),
        ],
      ),
    );
  }
}
