import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:heritage_spot/models/heritage_site.dart';
import 'package:heritage_spot/services/deep_link_manager.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

class QRCodeGenerator {
  static final QRCodeGenerator _instance = QRCodeGenerator._internal();

  factory QRCodeGenerator() => _instance;

  QRCodeGenerator._internal();

  // Generate QR code widget for a heritage site
  Widget generateQRCode(HeritageSite heritageSite, {double size = 200.0}) {
    final deepLinkManager = DeepLinkManager();
    final heritageSiteLink = deepLinkManager.generateSiteLink(heritageSite.id);
    final sandalwoodColor = Color(0xFF6D3B26);
    final characterColor = Color(0xFF8E4522);

    List<String> regionalChars = ["அ", "अ", "গ", "મ", "ಮ", "ব", "మ", "അ", "A"];

    return Stack(
      alignment: Alignment.center,
      children: [
        // QR Code
        QrImageView(
          data: heritageSiteLink,
          version: QrVersions.auto,
          errorCorrectionLevel: QrErrorCorrectLevel.H,
          size: size,
          backgroundColor: Colors.white,
          eyeStyle: QrEyeStyle(
            eyeShape: QrEyeShape.square,
            color: sandalwoodColor, // QR Code remains the same
          ),
          dataModuleStyle: QrDataModuleStyle(
            dataModuleShape: QrDataModuleShape.square,
            color: sandalwoodColor, // QR Code remains the same
          ),
          embeddedImage: AssetImage('assets/icon/icon.png'),
          embeddedImageStyle: QrEmbeddedImageStyle(
            size: Size(size * 0.30, size * 0.30),
          ),
        ),

        // Decorative Regional Characters Around the Central Image
        ...List.generate(regionalChars.length, (index) {
          double radius = size * 0.4; // Distance from center
          double angle =
              (2 * pi / regionalChars.length) * index; // Even distribution
          double x = radius * cos(angle);
          double y = radius * sin(angle);

          return Positioned(
            left: (size / 2) + x - (size * 0.06), // Centering adjustment
            top: (size / 2) + y - (size * 0.06), // Centering adjustment
            child: Text(
              regionalChars[index],
              style: TextStyle(
                fontSize: size * 0.12,
                fontWeight: FontWeight.bold,
                color: characterColor, // ONLY Character Color Changed
              ),
            ),
          );
        }),
      ],
    );
  }

  // Save QR code as image and share it
  Future<void> shareQRCode(
    HeritageSite heritageSite,
    BuildContext context,
  ) async {
    try {
      // Create a key to capture the QR code
      final qrKey = GlobalKey();

      // Create temporary widget containing the QR code with heritage site information
      final qrCodeWidget = RepaintBoundary(
        key: qrKey,
        child: Card(
          color: Colors.white,
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  heritageSite.name,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 16),
                generateQRCode(heritageSite, size: 200),
                SizedBox(height: 16),
                Text(
                  "Scan to view heritage site details in HeritageSpot app",
                  style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );

      // Render QR code widget to a temporary overlay
      final overlayEntry = OverlayEntry(
        builder:
            (context) => Positioned(
              bottom: -10000, // Position offscreen
              left: 0,
              child: SizedBox(width: 300, child: qrCodeWidget),
            ),
      );

      Overlay.of(context).insert(overlayEntry);

      // Add delay to ensure widget is rendered
      await Future.delayed(Duration(milliseconds: 300));

      // Capture the rendered widget
      RenderRepaintBoundary boundary =
          qrKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      ui.Image image = await boundary.toImage(pixelRatio: 5.0);
      ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );

      // Remove temporary overlay
      overlayEntry.remove();

      if (byteData != null) {
        // Save image to temporary file
        final tempDir = await getTemporaryDirectory();
        final file = File('${tempDir.path}/${heritageSite.id}_qrcode.png');
        await file.writeAsBytes(byteData.buffer.asUint8List());

        // Share the QR code image
        await Share.shareXFiles(
          [XFile(file.path)],
          text:
              '${heritageSite.name} - Scan this QR code to view heritage site details in HeritageSpot app',
          subject: heritageSite.name,
        );
      }
    } catch (e) {
      debugPrint("Error sharing QR code: $e");
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error sharing QR code")));
    }
  }
}
