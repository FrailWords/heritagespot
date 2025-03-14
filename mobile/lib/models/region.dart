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

  /// Get all temples across all states in this region
  List<String> get allTempleIds {
    return states.expand((state) => state.templeIds).toList();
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
          IndianState(id: 'tamil_nadu', name: 'Tamil Nadu', templeIds: []),
          IndianState(id: 'kerala', name: 'Kerala', templeIds: []),
          IndianState(id: 'karnataka', name: 'Karnataka', templeIds: []),
          IndianState(
            id: 'andhra_pradesh',
            name: 'Andhra Pradesh',
            templeIds: [],
          ),
          IndianState(id: 'telangana', name: 'Telangana', templeIds: []),
          IndianState(id: 'goa', name: 'Goa', templeIds: []),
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
            templeIds: [],
          ),
          IndianState(id: 'uttarakhand', name: 'Uttarakhand', templeIds: []),
          IndianState(id: 'delhi', name: 'Delhi', templeIds: []),
          IndianState(id: 'haryana', name: 'Haryana', templeIds: []),
          IndianState(
            id: 'jammu_kashmir',
            name: 'Jammu & Kashmir',
            templeIds: [],
          ),
          IndianState(
            id: 'himachal_pradesh',
            name: 'Himachal Pradesh',
            templeIds: [],
          ),
          IndianState(id: 'punjab', name: 'Punjab', templeIds: []),
        ],
      ),
      Region(
        id: 'west_india',
        name: 'West India',
        color: Colors.purple,
        icon: Icons.west,
        states: [
          IndianState(id: 'gujarat', name: 'Gujarat', templeIds: []),
          IndianState(id: 'maharashtra', name: 'Maharashtra', templeIds: []),
          IndianState(id: 'rajasthan', name: 'Rajasthan', templeIds: []),
        ],
      ),
      Region(
        id: 'east_india',
        name: 'East India',
        color: Colors.green,
        icon: Icons.east,
        states: [
          IndianState(id: 'odisha', name: 'Odisha', templeIds: []),
          IndianState(id: 'west_bengal', name: 'West Bengal', templeIds: []),
          IndianState(id: 'bihar', name: 'Bihar', templeIds: []),
          IndianState(id: 'jharkhand', name: 'Jharkhand', templeIds: []),
          IndianState(id: 'assam', name: 'Assam', templeIds: []),
          IndianState(
            id: 'arunachal_pradesh',
            name: 'Arunachal Pradesh',
            templeIds: [],
          ),
          IndianState(
            id: 'northeast',
            name: 'Other Northeast States',
            templeIds: [],
          ),
        ],
      ),
      Region(
        id: 'central_india',
        name: 'Central India',
        color: Colors.red,
        icon: Icons.location_on,
        states: [
          IndianState(
            id: 'madhya_pradesh',
            name: 'Madhya Pradesh',
            templeIds: [],
          ),
          IndianState(id: 'chhattisgarh', name: 'Chhattisgarh', templeIds: []),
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
