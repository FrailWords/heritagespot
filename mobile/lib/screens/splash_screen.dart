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
          // Language characters as decorative elements - now with more languages
          Positioned(
            top: 80,
            left: 40,
            child: LanguageCharacter('அ', Colors.amber.shade300),
          ),
          Positioned(
            top: 60,
            right: 60,
            child: LanguageCharacter('अ', Colors.orange.shade200),
          ),
          Positioned(
            bottom: 100,
            left: 60,
            child: LanguageCharacter('ಕ', Colors.brown.shade200),
          ),
          Positioned(
            bottom: 120,
            right: 40,
            child: LanguageCharacter('మ', Colors.amber.shade100),
          ),
          Positioned(
            top: MediaQuery.of(context).size.height * 0.4,
            left: 30,
            child: LanguageCharacter('A', Colors.orange.shade100),
          ),
          Positioned(
            bottom: 220,
            right: 50,
            child: LanguageCharacter('മ', Colors.brown.shade100),
          ),
          Positioned(
            top: MediaQuery.of(context).size.height * 0.3,
            right: 40,
            child: LanguageCharacter('म', Colors.purple.shade100),
          ),
          Positioned(
            bottom: 160,
            left: 120,
            child: LanguageCharacter('ব', Colors.green.shade100),
          ),
          Positioned(
            top: 140,
            left: 100,
            child: LanguageCharacter('ગ', Colors.blue.shade100),
          ),
          Positioned(
            top: 200,
            left: 200,
            child: LanguageCharacter('ا', Colors.purple.shade100),
          ),

          // Main content
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                // Your app icon
                Image.asset('assets/icon/icon.png', width: 120, height: 120),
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
                        'Covering all regions of India', // Added this line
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

// Custom widget for language characters
class LanguageCharacter extends StatelessWidget {
  final String character;
  final Color backgroundColor;

  LanguageCharacter(this.character, this.backgroundColor);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(color: backgroundColor, shape: BoxShape.circle),
      child: Center(
        child: Text(
          character,
          style: TextStyle(
            fontSize: 24,
            color: Color(0xFF8f5a3e),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}