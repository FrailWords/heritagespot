import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../models/temple.dart';
import '../screens/temple_detail_screen.dart';
import '../services/temple_data_service.dart';

class DeepLinkManager {
  static final DeepLinkManager _instance = DeepLinkManager._internal();

  factory DeepLinkManager() => _instance;

  DeepLinkManager._internal();

  final TempleDataService _templeDataService = TempleDataService();

  late AppLinks _appLinks;
  StreamSubscription? _deepLinkSubscription;

  final _deepLinkController = StreamController<String>.broadcast();

  Stream<String> get deepLinkStream => _deepLinkController.stream;

  Future<void> initDeepLinks(BuildContext context) async {
    // Initialize AppLinks
    _appLinks = AppLinks();

    // Get the initial link that opened the app
    try {
      final appLink = await _appLinks.getInitialLink();
      if (appLink != null) {
        debugPrint("App opened with initial link: $appLink");
        _handleDeepLink(appLink.toString(), context);
      }
    } catch (e) {
      debugPrint("Error retrieving initial deep link: $e");
    }

    // Listen for incoming links while the app is in the foreground
    _deepLinkSubscription = _appLinks.uriLinkStream.listen(
      (Uri uri) {
        debugPrint("Received foreground deep link: $uri");
        _handleDeepLink(uri.toString(), context);
      },
      onError: (error) {
        debugPrint("Deep link error: $error");
      },
    );
  }

  void dispose() {
    _deepLinkSubscription?.cancel();
    _deepLinkController.close();
  }

  Future<void> _handleDeepLink(String link, BuildContext context) async {
    try {
      final uri = Uri.parse(link);

      if (_isTempleDetailLink(uri)) {
        final templeId = _extractTempleId(uri);
        if (templeId != null && templeId.isNotEmpty) {
          _deepLinkController.add(templeId);
          await _navigateToTempleDetail(context, templeId);
        }
      }
    } catch (e) {
      debugPrint("Error handling deep link: $e");
    }
  }

  bool _isTempleDetailLink(Uri uri) {
    // Custom URI scheme: heritagespot://temples/[temple_id]
    if (uri.scheme == 'heritagespot' && uri.host == 'temples') {
      return true;
    }

    return false;
  }

  String? _extractTempleId(Uri uri) {
    try {
      if (uri.scheme == 'heritagespot' && uri.host == 'temples') {
        // Format: heritagespot://temples/[temple_id]
        return uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
      }
    } catch (e) {
      debugPrint("Error extracting temple ID: $e");
    }
    return null;
  }

  Future<void> _navigateToTempleDetail(
    BuildContext context,
    String templeId,
  ) async {
    try {
      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      // Get temple details
      final temple = await _templeDataService.getTemple(templeId);

      // Close loading indicator
      Navigator.of(context, rootNavigator: true).pop();

      if (temple != null) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (context) => TempleDetailScreen(temple: temple),
          ),
          (route) => route.isFirst,
        );
      } else {
        _showErrorDialog(
          context,
          "Temple not found",
          "We couldn't find the temple you're looking for.",
        );
      }
    } catch (e) {
      Navigator.of(context, rootNavigator: true).pop();
      _showErrorDialog(
        context,
        "Error",
        "An error occurred while loading the temple details.",
      );
      debugPrint("Error navigating to temple: $e");
    }
  }

  void _showErrorDialog(BuildContext context, String title, String message) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text("OK"),
              ),
            ],
          ),
    );
  }

  String generateTempleLink(String templeId) {
    return 'heritagespot://temples/$templeId';
  }

  Future<void> shareTemple(Temple temple, BuildContext context) async {
    final link = generateTempleLink(temple.id);
    final shareText =
        '${temple.name} - Explore this temple on HeritageSpot!\n$link';

    await Share.share(shareText, subject: temple.name);
  }
}
