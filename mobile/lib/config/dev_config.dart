import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

class DevConfig {
  // Enable this to use development features
  static const bool isDevelopmentMode = kDebugMode;

  // A fixed location for testing nearby searches (Tirupati, India)
  static final Position devLocation = Position(
    latitude: 13.6288,
    longitude: 79.4192,
    timestamp: DateTime.now(),
    accuracy: 0.0,
    altitude: 0.0,
    heading: 0.0,
    speed: 0.0,
    speedAccuracy: 0.0,
    // Include these for newer versions of Geolocator
    altitudeAccuracy: 0.0,
    headingAccuracy: 0.0,
  );

  // Predefined search terms for testing
  static const List<String> testSearchTerms = [
    'Krishna',
    'Shiva',
    'Meenakshi',
    'Tirupati',
    'Kerala',
    'Tamil Nadu',
  ];

  // Enable this to show debug overlays
  static const bool showDebugOverlay = false;

  // Enable this to simulate network delays
  static const bool simulateNetworkDelay = false;
  static const Duration networkDelay = Duration(milliseconds: 800);
}