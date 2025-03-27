import 'package:flutter/material.dart';

class SplashScreen extends StatelessWidget {
  final String initializationStatus;
  final double? loadingProgress;

  const SplashScreen({
    Key? key,
    this.initializationStatus = '',
    this.loadingProgress,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Main content
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                // Replacing SVG with PNG Icon
                Image.asset('assets/icon/icon.png', width: 160, height: 160),
                SizedBox(height: 24),
                // App name
                Text(
                  'HeritageSpot',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF8f5a3e),
                  ),
                ),
                SizedBox(height: 16),
                Text(
                  'Explore heritage sites across India',
                  style: TextStyle(fontSize: 16, color: Color(0xFF9b6a4f)),
                ),

                // Language support indicator - updated count
                Padding(
                  padding: const EdgeInsets.only(top: 40),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.translate, size: 16, color: Color(0xFF9b6a4f)),
                      SizedBox(width: 8),
                      Text(
                        'Available in 10 languages',
                        style: TextStyle(
                          fontSize: 14,
                          color: Color(0xFF9b6a4f),
                        ),
                      ),
                    ],
                  ),
                ),

                // Region coverage indicator
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.location_on,
                        size: 16,
                        color: Color(0xFF9b6a4f),
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Covering all regions of India',
                        style: TextStyle(
                          fontSize: 14,
                          color: Color(0xFF9b6a4f),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Add loading progress bar
          if (loadingProgress != null)
            Positioned(
              bottom: 80,
              left: 40,
              right: 40,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: loadingProgress,
                  backgroundColor: Colors.brown.shade50,
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF8f5a3e)),
                  minHeight: 8,
                ),
              ),
            ),

          // Add initialization status at the bottom
          Positioned(
            bottom: 50,
            left: 0,
            right: 0,
            child: Center(
              child: Text(
                initializationStatus,
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF9b6a4f),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}