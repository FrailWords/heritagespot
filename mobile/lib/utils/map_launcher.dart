import 'package:url_launcher/url_launcher.dart';
import 'dart:io' show Platform;

Future<void> launchMapsDirection(double lat, double lng, String label) async {
  try {
    // Encode the label to handle special characters
    final encodedLabel = Uri.encodeComponent(label);

    if (Platform.isIOS) {
      // Try Apple Maps first on iOS
      final appleMapsUrl = Uri.parse(
          'https://maps.apple.com/?q=$encodedLabel&ll=$lat,$lng'
      );
      if (await canLaunchUrl(appleMapsUrl)) {
        await launchUrl(appleMapsUrl);
        return;
      }

      // Fallback to Google Maps if available
      final googleMapsUrl = Uri.parse(
          'comgooglemaps://?q=$lat,$lng($encodedLabel)'
      );
      if (await canLaunchUrl(googleMapsUrl)) {
        await launchUrl(googleMapsUrl);
        return;
      }
    } else {
      // On Android, try geo URI first
      final geoUri = Uri.parse('geo:$lat,$lng?q=$lat,$lng($encodedLabel)');
      if (await canLaunchUrl(geoUri)) {
        await launchUrl(geoUri);
        return;
      }

      // Fallback to Google Maps URL
      final googleMapsUrl = Uri.parse(
          'https://www.google.com/maps/search/?api=1&query=$lat,$lng'
      );
      if (await canLaunchUrl(googleMapsUrl)) {
        await launchUrl(googleMapsUrl);
        return;
      }
    }

    throw 'Could not launch maps';
  } catch (e) {
    print('Error launching maps: $e');
    // You might want to show a snackbar or dialog here
    throw 'Could not launch maps: $e';
  }
}