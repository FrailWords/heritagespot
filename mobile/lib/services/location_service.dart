import 'dart:async';
import 'dart:math';

import 'package:geolocator/geolocator.dart';

import '../config/dev_config.dart';

class CustomLocationException implements Exception {
  final String message;

  CustomLocationException(this.message);

  @override
  String toString() => 'CustomLocationException: $message';
}

class LocationPermissionDeniedException extends CustomLocationException {
  LocationPermissionDeniedException(String message) : super(message);
}

class LocationServiceNotEnabledException extends CustomLocationException {
  LocationServiceNotEnabledException() : super('Location service is disabled');
}

class LocationService {
  static final LocationService _instance = LocationService._internal();

  factory LocationService() {
    return _instance;
  }

  LocationService._internal();

  Completer<Position?>? _currentLocationCompleter;
  Position? _cachedLocation;
  DateTime? _lastLocationTime;

  // Cache location for 5 minutes
  static const Duration _locationCacheTime = Duration(minutes: 5);
  static const Duration _locationTimeout = Duration(seconds: 30);

  Future<Position?> getCurrentLocation({
    bool forceRefresh = false,
    bool throwOnError = false,
  }) async {
    // Return cached location if still valid and not forcing refresh
    if (!forceRefresh && _cachedLocation != null && _lastLocationTime != null) {
      final timeSinceLastLocation = DateTime.now().difference(
        _lastLocationTime!,
      );
      if (timeSinceLastLocation < _locationCacheTime) {
        print(
          'LocationService: Returning cached location (${timeSinceLastLocation.inMinutes}m old)',
        );
        return _cachedLocation;
      }
    }

    // If a request is already in progress, return its future
    if (_currentLocationCompleter != null &&
        !_currentLocationCompleter!.isCompleted) {
      print(
        'LocationService: Request already in progress, returning existing future',
      );
      return _currentLocationCompleter!.future;
    }

    _currentLocationCompleter = Completer<Position?>();
    _performLocationRequest(throwOnError: throwOnError);
    return _currentLocationCompleter!.future;
  }

  Future<void> _performLocationRequest({bool throwOnError = false}) async {
    try {
      if (DevConfig.isDevelopmentMode) {
        print('LocationService: Development mode, returning dev location');
        _cacheLocation(DevConfig.devLocation);
        _currentLocationCompleter!.complete(DevConfig.devLocation);
        return;
      }

      // Check location service
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        print('LocationService: Location service not enabled');
        if (throwOnError) {
          _currentLocationCompleter!.completeError(
            LocationServiceNotEnabledException(),
          );
        } else {
          _currentLocationCompleter!.complete(null);
        }
        return;
      }

      // Check permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        print('LocationService: Location permission denied, requesting...');
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          print('LocationService: Location permission denied again');
          if (throwOnError) {
            _currentLocationCompleter!.completeError(
              LocationPermissionDeniedException('Location permission denied'),
            );
          } else {
            _currentLocationCompleter!.complete(null);
          }
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        print('LocationService: Location permission denied forever');
        if (throwOnError) {
          _currentLocationCompleter!.completeError(
            LocationPermissionDeniedException(
              'Location permission permanently denied',
            ),
          );
        } else {
          _currentLocationCompleter!.complete(null);
        }
        return;
      }

      print('LocationService: Getting current position...');

      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: const Duration(seconds: 25),
        ),
        desiredAccuracy: LocationAccuracy.low,
        timeLimit: const Duration(seconds: 25),
      ).timeout(
        _locationTimeout,
        onTimeout: () {
          print(
            'LocationService: Location request timed out after ${_locationTimeout.inSeconds}s',
          );
          throw TimeoutException(
            'Location request timed out',
            _locationTimeout,
          );
        },
      );

      print(
        'LocationService: Got position: ${position.latitude}, ${position.longitude}',
      );
      _cacheLocation(position);
      _currentLocationCompleter!.complete(position);
    } on TimeoutException catch (e) {
      print('LocationService: Caught TimeoutException: $e');
      if (throwOnError) {
        _currentLocationCompleter!.completeError(
          CustomLocationException('Location request timed out'),
        );
      } else {
        _currentLocationCompleter!.complete(null);
      }
    } catch (e) {
      print('LocationService: Error getting location: $e');
      if (throwOnError) {
        _currentLocationCompleter!.completeError(
          CustomLocationException('Failed to get location: $e'),
        );
      } else {
        _currentLocationCompleter!.complete(null);
      }
    }
  }

  void _cacheLocation(Position position) {
    _cachedLocation = position;
    _lastLocationTime = DateTime.now();
  }

  // Get cached location if available
  Position? getCachedLocation() {
    if (_cachedLocation != null && _lastLocationTime != null) {
      final timeSinceLastLocation = DateTime.now().difference(
        _lastLocationTime!,
      );
      if (timeSinceLastLocation < _locationCacheTime) {
        return _cachedLocation;
      }
    }
    return null;
  }

  // Clear cached location
  void clearLocationCache() {
    _cachedLocation = null;
    _lastLocationTime = null;
  }

  // Check if we have a recent location
  bool hasRecentLocation() {
    return getCachedLocation() != null;
  }

  // Utility methods
  double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371.0;
    final dLat = _degreesToRadians(lat2 - lat1);
    final dLon = _degreesToRadians(lon2 - lon1);

    final a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(_degreesToRadians(lat1)) *
            cos(_degreesToRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return R * c;
  }

  double _degreesToRadians(double degrees) {
    return degrees * (pi / 180);
  }
}
