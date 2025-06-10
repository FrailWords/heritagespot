import 'dart:async';
import 'dart:math';

import 'package:geolocator/geolocator.dart';

import '../config/dev_config.dart';

class LocationService {
  static final LocationService _instance = LocationService._internal();

  factory LocationService() {
    return _instance;
  }

  LocationService._internal();

  Completer<Position?>? _currentLocationCompleter;

  Future<Position?> getCurrentLocation() async {
    // If a request is already in progress, return its future.
    if (_currentLocationCompleter != null &&
        !_currentLocationCompleter!.isCompleted) {
      print(
        'LocationService: Request already in progress, returning existing future.',
      );
      return _currentLocationCompleter!.future;
    }

    _currentLocationCompleter = Completer<Position?>();

    // We'll wrap the core logic in an immediately invoked async function
    // to ensure that _currentLocationCompleter is always completed,
    // even if there's an unexpected error or a path not fully covered.
    _performLocationRequest();

    return _currentLocationCompleter!.future;
  }

  Future<void> _performLocationRequest() async {
    try {
      if (DevConfig.isDevelopmentMode) {
        print('LocationService: Development mode, returning dev location.');
        _currentLocationCompleter!.complete(DevConfig.devLocation);
        return;
      }

      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        print('LocationService: Location service not enabled.');
        _currentLocationCompleter!.complete(null);
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        print('LocationService: Location permission denied, requesting...');
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          print('LocationService: Location permission denied again.');
          _currentLocationCompleter!.complete(null);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        print('LocationService: Location permission denied forever.');
        _currentLocationCompleter!.complete(null);
        return;
      }

      print('LocationService: Getting current position...');
      // Explicitly await with a timeout to catch long-running getCurrentPosition
      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: const Duration(
            seconds: 15,
          ), // Geolocator's internal timeout
        ),
      ).timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          // Your added external timeout
          print(
            'LocationService: Geolocator.getCurrentPosition timed out externally.',
          );
          throw TimeoutException(
            'Geolocator.getCurrentPosition took too long.',
          );
        },
      );

      print(
        'LocationService: Got position: ${position.latitude}, ${position.longitude}',
      );
      _currentLocationCompleter!.complete(position);
    } on TimeoutException catch (e) {
      print('LocationService: Caught a TimeoutException: $e');
      _currentLocationCompleter!.complete(
        null,
      ); // Complete with null on timeout
    } catch (e) {
      print('LocationService: Error getting location: $e');
      _currentLocationCompleter!.complete(
        null,
      ); // Ensure completion on any error
    } finally {
      // It's good practice to ensure the completer is marked as completed
      // or prepare for the next request. For this pattern, it's sufficient
      // that _currentLocationCompleter.complete() is called in all branches.
    }
  }

  // Your existing utility methods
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
