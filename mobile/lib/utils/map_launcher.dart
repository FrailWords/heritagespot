import 'dart:io';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Launches maps application for directions to the specified coordinates
Future<void> launchMapsDirection(
  double latitude,
  double longitude,
  String label,
) async {
  try {
    final encodedLabel = Uri.encodeComponent(label);
    Uri uri;

    if (Platform.isAndroid) {
      uri = Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=$latitude,$longitude&destination_place_id=$encodedLabel',
      );
    } else if (Platform.isIOS) {
      uri = Uri.parse(
        'https://maps.apple.com/?q=$encodedLabel&ll=$latitude,$longitude',
      );
    } else {
      uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude',
      );
    }

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      // Fallback to a web URL if the maps app can't be launched
      final webUri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude',
      );
      if (await canLaunchUrl(webUri)) {
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      } else {
        debugPrint('Could not launch maps application or web URL');
      }
    }
  } catch (e) {
    debugPrint('Error launching maps: $e');
  }
}
