import 'package:flutter/material.dart';
import '../models/language.dart';

class SplashScreen extends StatelessWidget {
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
          // Added new language characters (Bengali, Marathi, Gujarati)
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
                  'Explore heritage sites across India',
                  style: TextStyle(
                    fontSize: 16,
                    color: Color(0xFF9b6a4f),
                  ),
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
                        'Available in 9 languages',  // Updated count from 6 to 9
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
                      Icon(Icons.location_on, size: 16, color: Color(0xFF9b6a4f)),
                      SizedBox(width: 8),
                      Text(
                        'Covering all regions of India',  // Added this line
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