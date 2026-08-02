import 'package:flutter/material.dart';
import 'package:heritage_spot/models/state.dart';

import '../providers/language_provider.dart';
import '../utils/strings.dart';

/// Model representing a geographical region of India
class Region {
  final String id;
  final String name;
  final List<IndianState> states;
  final Color color;
  final IconData icon;

  Region({
    required this.id,
    required this.name,
    required this.states,
    required this.color,
    required this.icon,
  });

  /// Get all heritage sites across all states in this region
  List<String> get allSiteIds {
    return states.expand((state) => state.siteIds).toList();
  }

  /// Get a state by its ID
  IndianState? getStateById(String stateId) {
    try {
      return states.firstWhere((state) => state.id == stateId);
    } catch (e) {
      return null;
    }
  }

  /// Factory method to create predefined regions
  static List<Region> getAllRegions() {
    return [
      Region(
        id: 'south_india',
        name: 'South India',
        color: Colors.orange,
        icon: Icons.south,
        states: [
          IndianState(id: 'tamil_nadu', name: 'Tamil Nadu', siteIds: []),
          IndianState(id: 'kerala', name: 'Kerala', siteIds: []),
          IndianState(id: 'karnataka', name: 'Karnataka', siteIds: []),
          IndianState(
            id: 'andhra_pradesh',
            name: 'Andhra Pradesh',
            siteIds: [],
          ),
          IndianState(id: 'telangana', name: 'Telangana', siteIds: []),
          IndianState(id: 'puducherry', name: 'Puducherry', siteIds: []),
          IndianState(id: 'lakshadweep', name: 'Lakshadweep', siteIds: []),
        ],
      ),
      Region(
        id: 'north_india',
        name: 'North India',
        color: Colors.blue,
        icon: Icons.north,
        states: [
          IndianState(
            id: 'uttar_pradesh',
            name: 'Uttar Pradesh',
            siteIds: [],
          ),
          IndianState(id: 'uttarakhand', name: 'Uttarakhand', siteIds: []),
          IndianState(id: 'delhi', name: 'Delhi', siteIds: []),
          IndianState(id: 'haryana', name: 'Haryana', siteIds: []),
          IndianState(
            id: 'jammu_kashmir',
            name: 'Jammu & Kashmir',
            siteIds: [],
          ),
          IndianState(
            id: 'himachal_pradesh',
            name: 'Himachal Pradesh',
            siteIds: [],
          ),
          IndianState(id: 'punjab', name: 'Punjab', siteIds: []),
          IndianState(id: 'chandigarh', name: 'Chandigarh', siteIds: []),
          IndianState(id: 'ladakh', name: 'Ladakh', siteIds: []),
        ],
      ),
      Region(
        id: 'west_india',
        name: 'West India',
        color: Colors.purple,
        icon: Icons.west,
        states: [
          IndianState(id: 'goa', name: 'Goa', siteIds: []),
          IndianState(id: 'gujarat', name: 'Gujarat', siteIds: []),
          IndianState(id: 'maharashtra', name: 'Maharashtra', siteIds: []),
          IndianState(id: 'rajasthan', name: 'Rajasthan', siteIds: []),
          IndianState(
            id: 'dnh_dd',
            name: 'Dadra and Nagar Haveli and Daman and Diu',
            siteIds: [],
          ),
        ],
      ),
      Region(
        id: 'east_india',
        name: 'East India',
        color: Colors.green,
        icon: Icons.east,
        states: [
          IndianState(id: 'odisha', name: 'Odisha', siteIds: []),
          IndianState(id: 'west_bengal', name: 'West Bengal', siteIds: []),
          IndianState(id: 'bihar', name: 'Bihar', siteIds: []),
          IndianState(id: 'jharkhand', name: 'Jharkhand', siteIds: []),
          IndianState(
            id: 'andaman_nicobar',
            name: 'Andaman & Nicobar Islands',
            siteIds: [],
          ),
        ],
      ),
      Region(
        id: 'central_india',
        name: 'Central India',
        color: Colors.red,
        icon: Icons.share_location,
        states: [
          IndianState(
            id: 'madhya_pradesh',
            name: 'Madhya Pradesh',
            siteIds: [],
          ),
          IndianState(id: 'chhattisgarh', name: 'Chhattisgarh', siteIds: []),
        ],
      ),
      Region(
        id: 'northeast_india',
        name: 'NorthEast India',
        color: Colors.deepPurpleAccent,
        icon: Icons.north_east,
        states: [
          IndianState(id: 'assam', name: 'Assam', siteIds: []),
          IndianState(
            id: 'arunachal_pradesh',
            name: 'Arunachal Pradesh',
            siteIds: [],
          ),
          IndianState(id: 'meghalaya', name: 'Meghalaya', siteIds: []),
          IndianState(id: 'nagaland', name: 'Nagaland', siteIds: []),
          IndianState(id: 'sikkim', name: 'Sikkim', siteIds: []),
          IndianState(id: 'tripura', name: 'Tripura', siteIds: []),
          IndianState(id: 'manipur', name: 'Manipur', siteIds: []),
          IndianState(id: 'mizoram', name: 'Mizoram', siteIds: []),
        ],
      ),
    ];
  }

  String getLocalizedName(
    BuildContext context,
    LanguageProvider languageProvider,
  ) {
    final languageCode = languageProvider.currentLanguage?.code ?? 'eng_Latn';
    switch (id) {
      case 'south_india':
        return AppStrings.get('south_india', languageCode);
      case 'north_india':
        return AppStrings.get('north_india', languageCode);
      case 'east_india':
        return AppStrings.get('east_india', languageCode);
      case 'west_india':
        return AppStrings.get('west_india', languageCode);
      case 'central_india':
        return AppStrings.get('central_india', languageCode);
      case 'northeast_india':
        return AppStrings.get('northeast_india', languageCode);
      default:
        return name;
    }
  }

  /// Find a region by state ID
  static Region? findRegionByStateId(String stateId) {
    for (final region in getAllRegions()) {
      for (final state in region.states) {
        if (state.id == stateId) {
          return region;
        }
      }
    }
    return null;
  }
}
