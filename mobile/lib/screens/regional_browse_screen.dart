import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../config/dev_config.dart';
import '../models/heritage_site.dart';
import '../models/region.dart'
    as app_region; // Import with alias to avoid conflict
import '../providers/language_provider.dart';
import '../services/heritage_site_service.dart';
import '../services/location_service.dart';
import '../theme/heritage_theme.dart';
import '../utils/strings.dart';
import '../widgets/heritage_site_card.dart';
import '../widgets/site_card_skeleton.dart';
import 'heritage_site_detail_screen.dart';

class RegionalBrowseScreen extends StatefulWidget {
  final String initialSiteType;

  const RegionalBrowseScreen({Key? key, this.initialSiteType = 'all'})
    : super(key: key);

  @override
  State<RegionalBrowseScreen> createState() => _RegionalBrowseScreenState();
}

class _RegionalBrowseScreenState extends State<RegionalBrowseScreen> {
  final _heritageSiteService = HeritageSiteService();
  final _locationService = LocationService();
  bool _isLoading = true;
  List<app_region.Region> _regions = [];

  // Selected region and state for filtering
  String? _selectedRegionId;
  String? _selectedStateId;
  String _selectedSiteType = 'all'; // For filtering by site type

  // Sites to display
  List<HeritageSite> _displaySites = [];

  // Counts by site type
  Map<String, int> _siteTypeCounts = {};

  // User location
  Position? _userLocation;

  @override
  void initState() {
    super.initState();
    _selectedSiteType = widget.initialSiteType;
    _loadRegions();
    _tryGetUserLocation();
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

  Future<void> _loadRegions() async {
    setState(() => _isLoading = true);

    try {
      // Only load sites matching the selected type if it's not 'all'
      final regions = await _heritageSiteService.loadRegionalHeritageSiteData(
        siteType: _selectedSiteType == 'all' ? null : _selectedSiteType,
      );

      // Calculate counts by site type - ensure this is called
      await _updateSiteTypeCounts();

      if (mounted) {
        setState(() {
          _regions = regions;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading regions: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // Update the counts of each site type
  Future<void> _updateSiteTypeCounts() async {
    try {
      final counts = await _heritageSiteService.getSiteTypeCounts(
        regionId: _selectedRegionId,
        stateId: _selectedStateId,
        siteType: _selectedSiteType == 'all' ? null : _selectedSiteType, // Add this filter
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

  Future<void> _loadSitesByRegion(String regionId) async {
    if (_selectedRegionId == regionId) {
      setState(() {
        _selectedRegionId = null;
        _selectedStateId = null;
        _displaySites = [];
      });

      // Important: Update counts after resetting
      await _updateSiteTypeCounts();
      return;
    }

    setState(() {
      _isLoading = true;
      _selectedRegionId = regionId;
      _selectedStateId = null;
    });

    try {
      final languageProvider = Provider.of<LanguageProvider>(
        context,
        listen: false,
      );
      final languageCode = languageProvider.currentLanguage?.code;

      // Get all sites for this region, filtered by type if needed
      List<HeritageSite> sites = await _heritageSiteService.getSitesByRegion(
        regionId,
        languageCode: languageCode,
        siteType: _selectedSiteType == 'all' ? null : _selectedSiteType,
      );

      // Sort by distance if user location is available
      final sortedSites = _sortSitesByDistance(sites, _userLocation);

      // Update site type counts for this region
      await _updateSiteTypeCounts();

      if (mounted) {
        setState(() {
          _displaySites = sortedSites;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading sites by region: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadSitesByState(String stateId) async {
    if (_selectedStateId == stateId) {
      setState(() {
        _selectedStateId = null;
        // Go back to showing all sites in the region
        _loadSitesByRegion(_selectedRegionId!);
      });
      // Important: Update counts after resetting
      await _updateSiteTypeCounts();
      return;
    }

    setState(() {
      _isLoading = true;
      _selectedStateId = stateId;
    });

    try {
      final languageProvider = Provider.of<LanguageProvider>(
        context,
        listen: false,
      );
      final languageCode = languageProvider.currentLanguage?.code;

      // Get sites for this state, filtered by type if needed
      List<HeritageSite> sites = await _heritageSiteService.getSitesByState(
        stateId,
        languageCode: languageCode,
        siteType: _selectedSiteType == 'all' ? null : _selectedSiteType,
      );

      // Sort by distance if user location is available
      final sortedSites = _sortSitesByDistance(sites, _userLocation);

      // Update site type counts for this state
      await _updateSiteTypeCounts();

      if (mounted) {
        setState(() {
          _displaySites = sortedSites;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading sites by state: $e');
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

  // Handle site type selection change
  void _onSiteTypeChanged(String? newType) {
    if (newType != null && newType != _selectedSiteType) {
      setState(() {
        _selectedSiteType = newType;
        _isLoading = true; // Show loading state
      });

      // Reload data with the new filter
      if (_selectedStateId != null) {
        _loadSitesByState(_selectedStateId!).then((_) {
          // After loading sites, update the counts
          _updateSiteTypeCounts().then((_) {
            if (mounted) {
              setState(() {
                _isLoading = false;
              });
            }
          });
        });
      } else if (_selectedRegionId != null) {
        _loadSitesByRegion(_selectedRegionId!).then((_) {
          // After loading sites, update the counts
          _updateSiteTypeCounts().then((_) {
            if (mounted) {
              setState(() {
                _isLoading = false;
              });
            }
          });
        });
      } else {
        _loadRegions().then((_) {
          if (mounted) {
            setState(() {
              _isLoading = false;
            });
          }
        });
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
          ),
          _buildSiteTypeChip(
            'temple',
            'temples',
            Icons.temple_hindu,
            _siteTypeCounts['temple'] ?? 0,
          ),
          _buildSiteTypeChip(
            'mosque',
            'mosques',
            Icons.mosque,
            _siteTypeCounts['mosque'] ?? 0,
          ),
          _buildSiteTypeChip(
            'church',
            'churches',
            Icons.church,
            _siteTypeCounts['church'] ?? 0,
          ),
          _buildSiteTypeChip(
            'fort',
            'forts',
            Icons.domain,
            _siteTypeCounts['fort'] ?? 0,
          ),
          _buildSiteTypeChip(
            'palace',
            'palaces',
            Icons.account_balance,
            _siteTypeCounts['palace'] ?? 0,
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
        onSelected: count > 0 ? (_) => _onSiteTypeChanged(type) : null,
        backgroundColor: color.withOpacity(0.1),
        selectedColor: color.withOpacity(0.2),
        checkmarkColor: color,
        labelStyle: TextStyle(
          color: isSelected ? color : HeritageTheme.textMedium,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
        avatar: Icon(icon, color: isSelected ? color : HeritageTheme.textLight),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Get current language
    final languageProvider = Provider.of<LanguageProvider>(context);
    final languageCode = languageProvider.currentLanguage?.code ?? 'eng_Latn';

    return Scaffold(
      backgroundColor: HeritageTheme.background,
      appBar: AppBar(
        title: Text(_getLocalizedString('browse_by_region')),
        elevation: 0,
      ),
      body:
          _isLoading && _displaySites.isEmpty
              ? _buildLoadingState()
              : Column(
                children: [
                  // Site Type Filter
                  _buildSiteTypeSelector(),

                  // Region filters
                  _buildRegionFilters(),

                  // Selected region's states
                  if (_selectedRegionId != null) _buildStateFilters(),

                  // Results
                  Expanded(
                    child:
                        _selectedRegionId == null
                            ? _buildRegionGrid()
                            : _displaySites.isEmpty && !_isLoading
                            ? _buildEmptyState()
                            : _buildSiteList(),
                  ),
                ],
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

  Widget _buildRegionFilters() {
    final languageProvider = Provider.of<LanguageProvider>(context);

    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _regions.length,
        itemBuilder: (context, index) {
          final region = _regions[index];
          final isSelected = _selectedRegionId == region.id;

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: FilterChip(
              label: Text(region.getLocalizedName(context, languageProvider)),
              selected: isSelected,
              onSelected: (_) => _loadSitesByRegion(region.id),
              selectedColor: region.color.withOpacity(0.2),
              backgroundColor: region.color.withOpacity(0.1),
              avatar: Icon(
                region.icon,
                color: isSelected ? region.color : Colors.grey,
              ),
              labelStyle: TextStyle(
                color: isSelected ? region.color : HeritageTheme.textMedium,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStateFilters() {
    final languageProvider = Provider.of<LanguageProvider>(context);
    final selectedRegion = _regions.firstWhere(
      (region) => region.id == _selectedRegionId,
      orElse: () => app_region.Region.getAllRegions()[0],
    );

    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: selectedRegion.states.length,
        itemBuilder: (context, index) {
          final state = selectedRegion.states[index];
          final isSelected = _selectedStateId == state.id;

          // Skip empty states
          if (state.siteIds.isEmpty) {
            return SizedBox.shrink();
          }

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: FilterChip(
              label: Text(state.getLocalizedName(context, languageProvider)),
              selected: isSelected,
              onSelected: (_) => _loadSitesByState(state.id),
              selectedColor: selectedRegion.color.withOpacity(0.2),
              backgroundColor: selectedRegion.color.withOpacity(0.1),
              avatar: Text(
                '${state.siteIds.length}',
                style: TextStyle(
                  color: isSelected ? selectedRegion.color : Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
              ),
              labelStyle: TextStyle(
                color:
                    isSelected
                        ? selectedRegion.color
                        : HeritageTheme.textMedium,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          );
        },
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

        // Calculate totalSites based on the current filter
        int totalSites;

        if (_selectedSiteType == 'all') {
          // For "all" sites, use the total count from the region data
          totalSites = region.states.fold(
            0,
            (sum, state) => sum + state.siteIds.length,
          );
        } else {
          // For filtered view, show the total from the region
          // but add an indicator that this represents filtered data
          totalSites = region.states.fold(
            0,
            (sum, state) => sum + state.siteIds.length,
          );
        }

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
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child:
                            _selectedSiteType == 'all'
                                ? Text(
                                  '$totalSites ${_getLocalizedString('sites')}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey[700],
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                )
                                : Text(
                                  '${_getLocalizedString("viewing")} ${_selectedSiteType}s',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey[700],
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                      ),
                      if (_selectedSiteType != 'all') ...[
                        const SizedBox(width: 4),
                        Icon(
                          HeritageTheme.getSiteIcon(_selectedSiteType),
                          size: 13,
                          color: HeritageTheme.getSiteColor(_selectedSiteType),
                        ),
                      ],
                    ],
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
    if (_isLoading) {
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
      padding: const EdgeInsets.all(16),
      itemCount: _displaySites.length,
      itemBuilder: (context, index) {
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
