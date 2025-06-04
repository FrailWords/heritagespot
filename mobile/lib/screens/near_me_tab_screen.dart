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
import '../theme/heritage_theme.dart';
import '../utils/strings.dart';
import '../widgets/heritage_site_card.dart';
import '../widgets/site_card_skeleton.dart';

class NearMeTabScreen extends StatefulWidget {
  @override
  _NearMeTabScreenState createState() => _NearMeTabScreenState();
}

class _NearMeTabScreenState extends State<NearMeTabScreen> {
  final _heritageSiteService = HeritageSiteService();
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
    _languageProvider = Provider.of<LanguageProvider>(context, listen: false);
    _languageProvider?.addLanguageChangeListener(_onLanguageChanged);
    _loadNearbySites();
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
      await _loadNearbySites();
      _refreshController.refreshCompleted();
    } catch (e) {
      _refreshController.refreshFailed();
      print('Near me tab refresh error: $e');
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
      _showError(_getLocalizedString('location_error') + ': ${e.toString()}');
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
      _loadNearbySites();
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
          _loadNearbySites();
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
          // Header for Near Me
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getLocalizedString('near_me'),
                  style: HeritageTheme.headingMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  _getLocalizedString('showing_nearby_sites'),
                  style: HeritageTheme.bodyMedium,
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
            _isFirstLoad ? Icons.near_me : Icons.search_off,
            size: 64,
            color: HeritageTheme.neutral2,
          ),
          const SizedBox(height: 16),
          Text(
            _isFirstLoad
                ? _getLocalizedString('finding_nearby_sites')
                : _getLocalizedString('no_nearby_sites_found'),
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
