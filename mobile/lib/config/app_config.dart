import 'dart:io';

import 'package:flutter/foundation.dart';

class AppConfig {
  static String get apiUrl {
    return "http://ec2-54-146-180-140.compute-1.amazonaws.com/api/v1";

    // if (kDebugMode) {
    //   // Platform-specific localhost addresses
    //   if (Platform.isAndroid) {
    //     return 'http://10.0.2.2:8000/api/v1'; // Android emulator
    //     // return 'http://localhost:8000/api/v1'; // Android emulator
    //   } else if (Platform.isIOS) {
    //     return 'http://localhost:8000/api/v1'; // iOS simulator
    //   } else {
    //     return 'http://localhost:8000/api/v1'; // Web/desktop
    //   }
    // } else {
    //   return "http://ec2-54-146-180-140.compute-1.amazonaws.com/api/v1";
    // }

  }

  // Add other configuration items
  static const int cacheExpirationDays = 7;
  static const double defaultSearchRadius = 10.0; // kilometers
}
