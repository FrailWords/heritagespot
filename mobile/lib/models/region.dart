import 'package:flutter/material.dart';

/// Model representing a geographical region of India
class Region {
  final String id;
  final String name;
  final List<State> states;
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
  State? getStateById(String stateId) {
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
          State(id: 'tamil_nadu', name: 'Tamil Nadu', templeIds: []),
          State(id: 'kerala', name: 'Kerala', templeIds: []),
          State(id: 'karnataka', name: 'Karnataka', templeIds: []),
          State(id: 'andhra_pradesh', name: 'Andhra Pradesh', templeIds: []),
          State(id: 'telangana', name: 'Telangana', templeIds: []),
          State(id: 'goa', name: 'Goa', templeIds: []),
        ],
      ),
      Region(
        id: 'north_india',
        name: 'North India',
        color: Colors.blue,
        icon: Icons.north,
        states: [
          State(id: 'uttar_pradesh', name: 'Uttar Pradesh', templeIds: []),
          State(id: 'uttarakhand', name: 'Uttarakhand', templeIds: []),
          State(id: 'delhi', name: 'Delhi', templeIds: []),
          State(id: 'haryana', name: 'Haryana', templeIds: []),
          State(id: 'jammu_kashmir', name: 'Jammu & Kashmir', templeIds: []),
          State(id: 'himachal_pradesh', name: 'Himachal Pradesh', templeIds: []),
          State(id: 'punjab', name: 'Punjab', templeIds: []),
        ],
      ),
      Region(
        id: 'west_india',
        name: 'West India',
        color: Colors.purple,
        icon: Icons.west,
        states: [
          State(id: 'gujarat', name: 'Gujarat', templeIds: []),
          State(id: 'maharashtra', name: 'Maharashtra', templeIds: []),
          State(id: 'rajasthan', name: 'Rajasthan', templeIds: []),
        ],
      ),
      Region(
        id: 'east_india',
        name: 'East India',
        color: Colors.green,
        icon: Icons.east,
        states: [
          State(id: 'odisha', name: 'Odisha', templeIds: []),
          State(id: 'west_bengal', name: 'West Bengal', templeIds: []),
          State(id: 'bihar', name: 'Bihar', templeIds: []),
          State(id: 'jharkhand', name: 'Jharkhand', templeIds: []),
          State(id: 'assam', name: 'Assam', templeIds: []),
          State(id: 'arunachal_pradesh', name: 'Arunachal Pradesh', templeIds: []),
          State(id: 'northeast', name: 'Other Northeast States', templeIds: []),
        ],
      ),
      Region(
        id: 'central_india',
        name: 'Central India',
        color: Colors.red,
        icon: Icons.location_on,
        states: [
          State(id: 'madhya_pradesh', name: 'Madhya Pradesh', templeIds: []),
          State(id: 'chhattisgarh', name: 'Chhattisgarh', templeIds: []),
        ],
      ),
    ];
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

/// Model representing a state within a region
class State {
  final String id;
  final String name;
  final List<String> templeIds;

  State({
    required this.id,
    required this.name,
    required this.templeIds,
  });

  /// Add a temple ID to the state
  void addTempleId(String templeId) {
    if (!templeIds.contains(templeId)) {
      templeIds.add(templeId);
    }
  }
}