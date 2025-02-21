import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

class DevConfig {
  static const bool isDevelopmentMode = kDebugMode;

  // Tirupati temple coordinates
  static final Position devLocation = Position(
    latitude: 13.6833,
    longitude: 79.3474,
    timestamp: DateTime.now(),
    accuracy: 0,
    altitude: 0,
    heading: 0,
    speed: 0,
    speedAccuracy: 0,
    altitudeAccuracy: 0,
    headingAccuracy: 0,
  );
}