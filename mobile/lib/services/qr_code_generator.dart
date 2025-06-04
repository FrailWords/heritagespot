import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:heritage_spot/models/heritage_site.dart';
import 'package:heritage_spot/services/deep_link_manager.dart';
import 'package:heritage_spot/theme/heritage_theme.dart';
import 'package:heritage_spot/utils/strings.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../providers/language_provider.dart';

class QRCodeGenerator {
  static final QRCodeGenerator _instance = QRCodeGenerator._internal();

  factory QRCodeGenerator() => _instance;

  QRCodeGenerator._internal();

  // Helper method to get localized strings
  String _getLocalizedString(BuildContext context, String key) {
    final languageProvider = Provider.of<LanguageProvider>(
      context,
      listen: false,
    );
    final languageCode = languageProvider.currentLanguage?.code ?? 'eng_Latn';
    return AppStrings.get(key, languageCode);
  }

  // Generate simplified QR code widget (no logo, clean design)
  Widget generateQRCode(HeritageSite heritageSite, {double size = 200.0}) {
    final deepLinkManager = DeepLinkManager();
    final heritageSiteLink = deepLinkManager.generateSiteLink(heritageSite.id);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: HeritageTheme.primary, width: 3),
      ),
      padding: const EdgeInsets.all(12),
      child: QrImageView(
        data: heritageSiteLink,
        version: QrVersions.auto,
        errorCorrectionLevel:
            QrErrorCorrectLevel.M, // Lower error correction since no logo
        size: size - 24, // Account for padding
        backgroundColor: Colors.white,
        eyeStyle: QrEyeStyle(
          eyeShape: QrEyeShape.square,
          color: HeritageTheme.secondary, // Brown QR code
        ),
        dataModuleStyle: QrDataModuleStyle(
          dataModuleShape: QrDataModuleShape.square,
          color: HeritageTheme.secondary, // Brown QR code
        ),
        // No embedded image - clean QR code only
      ),
    );
  }

  // Save QR code as image and share it
  Future<void> shareQRCode(
    HeritageSite heritageSite,
    BuildContext context,
  ) async {
    // Cache required values from context before async operations
    final scanText = _getLocalizedString(context, 'scan_qr_details');
    final errorSharingText = _getLocalizedString(context, 'error_sharing_qr');

    // Create a key to capture the QR code
    final qrKey = GlobalKey();
    OverlayEntry? overlayEntry;

    try {
      // Create simplified QR code widget for sharing matching the design
      final qrCodeWidget = RepaintBoundary(
        key: qrKey,
        child: Container(
          width: 350,
          decoration: BoxDecoration(
            color:
                HeritageTheme.tertiaryLight, // Cream background like in design
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Site name - brown text on cream background
              Text(
                heritageSite.name,
                style: HeritageTheme.headingMedium.copyWith(
                  color: HeritageTheme.secondary, // Brown text
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),

              const SizedBox(height: 24),

              // QR Code - simplified design
              generateQRCode(heritageSite, size: 200),

              const SizedBox(height: 24),

              // Description text
              Text(
                scanText,
                style: HeritageTheme.bodyMedium.copyWith(
                  color: HeritageTheme.neutral2, // Dark text
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),

              const SizedBox(height: 16),

              // Buttons row like in design
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {}, // Will be handled outside
                      icon: Icon(Icons.close, color: HeritageTheme.neutral2),
                      label: Text(
                        'Close',
                        style: TextStyle(color: HeritageTheme.neutral2),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: HeritageTheme.neutral2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {}, // Will be handled outside
                      icon: Icon(Icons.share, color: Colors.white),
                      label: Text(
                        'Share QR Code',
                        style: TextStyle(color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: HeritageTheme.primary, // Blue button
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );

      // Render QR code widget to a temporary overlay
      overlayEntry = OverlayEntry(
        builder:
            (context) => Positioned(
              bottom: -10000, // Position offscreen
              left: 0,
              child: qrCodeWidget,
            ),
      );

      // Check if context is still valid
      if (!context.mounted) return;
      Overlay.of(context).insert(overlayEntry);

      // Add delay to ensure widget is rendered
      await Future.delayed(const Duration(milliseconds: 300));

      // Capture the rendered widget
      RenderRepaintBoundary boundary =
          qrKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );

      // Remove temporary overlay
      overlayEntry.remove();
      overlayEntry = null;

      if (byteData != null) {
        // Save image to temporary file
        final tempDir = await getTemporaryDirectory();
        final file = File('${tempDir.path}/${heritageSite.id}_qrcode.png');
        await file.writeAsBytes(byteData.buffer.asUint8List());

        // Share the QR code image with localized text
        await Share.shareXFiles(
          [XFile(file.path)],
          text: '${heritageSite.name} - $scanText',
          subject: heritageSite.name,
        );
      }
    } catch (e) {
      debugPrint("Error sharing QR code: $e");

      // Remove overlay if it exists and an error occurred
      overlayEntry?.remove();

      // Check if the widget is still mounted before using the context
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorSharingText),
            backgroundColor: HeritageTheme.error,
          ),
        );
      }
    }
  }

  // Generate a simple QR code for display in dialogs (matches design)
  Widget generateSimpleQRCode(
    HeritageSite heritageSite, {
    double size = 200.0,
  }) {
    final deepLinkManager = DeepLinkManager();
    final heritageSiteLink = deepLinkManager.generateSiteLink(heritageSite.id);

    return QrImageView(
      data: heritageSiteLink,
      version: QrVersions.auto,
      errorCorrectionLevel: QrErrorCorrectLevel.M, // Lower since no logo
      size: size,
      backgroundColor: Colors.white,
      eyeStyle: QrEyeStyle(
        eyeShape: QrEyeShape.square,
        color: HeritageTheme.secondary, // Brown QR code
      ),
      dataModuleStyle: QrDataModuleStyle(
        dataModuleShape: QrDataModuleShape.square,
        color: HeritageTheme.secondary, // Brown QR code
      ),
      // No embedded image - clean design
    );
  }
}
