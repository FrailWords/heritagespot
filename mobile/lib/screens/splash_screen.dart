import 'package:flutter/material.dart';

class SplashScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Language characters as decorative elements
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

          // Main content
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                // Your app icon
                Image.asset(
                  'assets/icon/icon.png',
                  width: 120,
                  height: 120,
                ),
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
                  'Explore heritage sites across Southern India',
                  style: TextStyle(
                    fontSize: 16,
                    color: Color(0xFF9b6a4f),
                  ),
                ),

                // Language support indicator
                Padding(
                  padding: const EdgeInsets.only(top: 40),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.translate, size: 16, color: Color(0xFF9b6a4f)),
                      SizedBox(width: 8),
                      Text(
                        'Available in 6 languages',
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
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
      ),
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