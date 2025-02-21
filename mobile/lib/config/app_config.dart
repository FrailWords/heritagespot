import 'dart:io';

class AppConfig {
  static String get apiUrl {
    // Platform-specific localhost addresses
    if (Platform.isAndroid) {
      // return 'http://10.0.2.2:8000/api/v1'; // Android emulator
      return 'http://localhost:8000/api/v1'; // Android emulator
    } else if (Platform.isIOS) {
      return 'http://localhost:8000/api/v1'; // iOS simulator
    } else {
      return 'http://localhost:8000/api/v1'; // Web/desktop
    }
  }

  // Add other configuration items
  static const int cacheExpirationDays = 7;
  static const double defaultSearchRadius = 10.0; // kilometers
}
