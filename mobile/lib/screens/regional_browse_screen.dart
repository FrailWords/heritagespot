import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../config/dev_config.dart';
import '../models/region.dart'
    as app_region; // Import with alias to avoid conflict with State class
import '../models/temple.dart';
import '../providers/language_provider.dart';
import '../services/location_service.dart';
import '../services/temple_data_service.dart';
import '../utils/strings.dart';
import '../widgets/temple_card.dart';
import '../widgets/temple_card_skeleton.dart';
import 'temple_detail_screen.dart';

class RegionalBrowseScreen extends StatefulWidget {
  const RegionalBrowseScreen({Key? key}) : super(key: key);

  @override
  State<RegionalBrowseScreen> createState() => _RegionalBrowseScreenState();
}

class _RegionalBrowseScreenState extends State<RegionalBrowseScreen> {
  final _templeDataService = TempleDataService();
  final _locationService = LocationService();
  bool _isLoading = true;
  List<app_region.Region> _regions = [];

  // Selected region and state for filtering
  String? _selectedRegionId;
  String? _selectedStateId;

  // Temples to display
  List<Temple> _displayTemples = [];

  // User location
  Position? _userLocation;

  @override
  void initState() {
    super.initState();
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
      final regions = await _templeDataService.loadRegionalTempleData();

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

  Future<void> _loadTemplesByRegion(String regionId) async {
    if (_selectedRegionId == regionId) {
      setState(() {
        _selectedRegionId = null;
        _selectedStateId = null;
        _displayTemples = [];
      });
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

      final temples = await _templeDataService.getTemplesByRegion(
        regionId,
        languageCode: languageCode,
      );

      // Sort by distance if user location is available
      final sortedTemples = _sortTemplesByDistance(temples, _userLocation);

      if (mounted) {
        setState(() {
          _displayTemples = sortedTemples;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading temples by region: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadTemplesByState(String stateId) async {
    if (_selectedStateId == stateId) {
      setState(() {
        _selectedStateId = null;
        // Go back to showing all temples in the region
        _loadTemplesByRegion(_selectedRegionId!);
      });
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

      final temples = await _templeDataService.getTemplesByState(
        stateId,
        languageCode: languageCode,
      );

      // Sort by distance if user location is available
      final sortedTemples = _sortTemplesByDistance(temples, _userLocation);

      if (mounted) {
        setState(() {
          _displayTemples = sortedTemples;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading temples by state: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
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

  @override
  Widget build(BuildContext context) {
    // Get current language
    final languageProvider = Provider.of<LanguageProvider>(context);
    final languageCode = languageProvider.currentLanguage?.code ?? 'eng_Latn';

    return Scaffold(
      appBar: AppBar(
        title: Text(_getLocalizedString('browse_by_region')),
        elevation: 0,
      ),
      body:
          _isLoading && _displayTemples.isEmpty
              ? _buildLoadingState()
              : Column(
                children: [
                  // Region filters
                  _buildRegionFilters(),

                  // Selected region's states
                  if (_selectedRegionId != null) _buildStateFilters(),

                  // Results
                  Expanded(
                    child:
                        _selectedRegionId == null
                            ? _buildRegionGrid()
                            : _displayTemples.isEmpty && !_isLoading
                            ? _buildEmptyState()
                            : _buildTempleList(),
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
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(_getLocalizedString('loading')),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.temple_hindu, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          Text(
            _getLocalizedString('no_temples_found'),
            style: TextStyle(fontSize: 18, color: Colors.grey),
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
              // Use localized name
              selected: isSelected,
              onSelected: (_) => _loadTemplesByRegion(region.id),
              selectedColor: region.color.withOpacity(0.2),
              avatar: Icon(
                region.icon,
                color: isSelected ? region.color : Colors.grey,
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
          if (state.templeIds.isEmpty) {
            return SizedBox.shrink();
          }

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: FilterChip(
              label: Text(state.getLocalizedName(context, languageProvider)),
              // Use localized name
              selected: isSelected,
              onSelected: (_) => _loadTemplesByState(state.id),
              selectedColor: selectedRegion.color.withOpacity(0.2),
              avatar: Text(
                '${state.templeIds.length}',
                style: TextStyle(
                  color: isSelected ? selectedRegion.color : Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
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
        final totalTemples = region.states.fold(
          0,
          (sum, state) => sum + state.templeIds.length,
        );

        return InkWell(
          onTap: () => _loadTemplesByRegion(region.id),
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
                Icon(region.icon, size: 48, color: region.color),
                const SizedBox(height: 12),
                Text(
                  region.getLocalizedName(context, languageProvider),
                  // Use localized name
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: region.color,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  '$totalTemples ${_getLocalizedString('temples')}',
                  style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTempleList() {
    if (_isLoading) {
      return ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 5,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: TempleCardSkeleton(),
          );
        },
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _displayTemples.length,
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
                          TempleDetailScreen(temple: _displayTemples[index]),
                ),
              );
            },
            child: TempleCard(
              temple: _displayTemples[index],
              userLocation: _userLocation, // Pass user location
              showDistance:
                  _userLocation !=
                  null, // Show distance if we have user location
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
