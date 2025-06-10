import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../models/heritage_site.dart';
import '../screens/heritage_site_detail_screen.dart';
import '../services/heritage_site_service.dart';

class DeepLinkManager {
  static final DeepLinkManager _instance = DeepLinkManager._internal();

  factory DeepLinkManager() => _instance;

  DeepLinkManager._internal();

  final HeritageSiteService _heritageSiteService = HeritageSiteService();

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

      if (_isSiteDetailLink(uri)) {
        final siteId = _extractSiteId(uri);
        if (siteId != null && siteId.isNotEmpty) {
          _deepLinkController.add(siteId);
          await _navigateToSiteDetail(context, siteId);
        }
      }
    } catch (e) {
      debugPrint("Error handling deep link: $e");
    }
  }

  bool _isSiteDetailLink(Uri uri) {
    if (uri.scheme == 'heritagespot' && uri.host == 'sites') {
      return true;
    }

    return false;
  }

  String? _extractSiteId(Uri uri) {
    try {
      if (uri.scheme == 'heritagespot' && uri.host == 'sites') {
        // Format: heritagespot://sites/[site_id]
        return uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
      }
    } catch (e) {
      debugPrint("Error extracting site ID: $e");
    }
    return null;
  }

  Future<void> _navigateToSiteDetail(
    BuildContext context,
    String siteId,
  ) async {
    try {
      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      // Get site details
      final site = await _heritageSiteService.getSite(siteId);

      // Close loading indicator
      Navigator.of(context, rootNavigator: true).pop();

      if (site != null) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder:
                (context) => HeritageSiteDetailScreen(
                  site: site,
                  heroTag: 'site_image_${site.id}_deep_link',
                ),
          ),
          (route) => route.isFirst,
        );
      } else {
        _showErrorDialog(
          context,
          "Site not found",
          "We couldn't find the site you're looking for.",
        );
      }
    } catch (e) {
      Navigator.of(context, rootNavigator: true).pop();
      _showErrorDialog(
        context,
        "Error",
        "An error occurred while loading the site details.",
      );
      debugPrint("Error navigating to site: $e");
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

  String generateSiteLink(String siteId) {
    return 'heritagespot://sites/$siteId';
  }

  Future<void> shareSite(HeritageSite site, BuildContext context) async {
    final link = generateSiteLink(site.id);
    final shareText =
        '${site.name} - Explore this ${site.type} on HeritageSpot!\n$link';

    await Share.share(shareText, subject: site.name);
  }
}
