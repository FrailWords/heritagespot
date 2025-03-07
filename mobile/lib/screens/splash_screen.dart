import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile/services/temple_data_service.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers/language_provider.dart';
import '../utils/strings.dart';
import '../widgets/language_selector.dart';
import 'main_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  final _templeDataService = TempleDataService();
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  bool _isFirstLaunch = false;
  bool _isLoading = true;
  bool _dataLoaded = false;
  String _loadingMessage = 'Initializing...';

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _checkFirstLaunch();
    _loadTempleData();
  }

  void _setupAnimations() {
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );

    _animationController.forward();
  }

  Future<void> _checkFirstLaunch() async {
    final prefs = await SharedPreferences.getInstance();
    final isFirstLaunch = prefs.getBool('first_launch') ?? true;

    if (mounted) {
      // Add this check
      setState(() {
        _isFirstLaunch = isFirstLaunch;
      });
    }

    if (isFirstLaunch) {
      // Wait for animation to complete before showing language selection
      await Future.delayed(const Duration(milliseconds: 1500));
    } else {
      // If not first launch, wait shorter time and proceed to main screen
      await Future.delayed(const Duration(milliseconds: 1000));
      _navigateToMainIfReady();
    }
  }

  Future<void> _loadTempleData() async {
    try {
      if (mounted) {
        setState(() {
          _loadingMessage = AppStrings.get(
            'loading_temple_data',
            Provider.of<LanguageProvider>(
                  context,
                  listen: false,
                ).currentLanguage?.code ??
                'eng_Latn',
          );
        });
      }

      try {
        await _templeDataService.loadTempleDataFromAssets();
      } catch (e) {
        print('Error loading data: $e');
        // Continue to main screen anyway
        _isLoading = false;
        _dataLoaded = true;
      }

      if (mounted) {
        setState(() {
          _dataLoaded = true;
          _isLoading = false;
          _loadingMessage = AppStrings.get(
            'data_loaded_successfully',
            Provider.of<LanguageProvider>(
                  context,
                  listen: false,
                ).currentLanguage?.code ??
                'eng_Latn',
          );
        });
      }

      _navigateToMainIfReady();
    } catch (e) {
      print('Error loading temple data: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadingMessage =
              '${AppStrings.get('error_loading', Provider.of<LanguageProvider>(context, listen: false).currentLanguage?.code ?? 'eng_Latn')}: ${e.toString().substring(0, min(50, e.toString().length))}...';
        });
      }

      // Show error if data couldn't be loaded and widget is still mounted
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppStrings.get(
                'error_loading',
                Provider.of<LanguageProvider>(
                      context,
                      listen: false,
                    ).currentLanguage?.code ??
                    'eng_Latn',
              ),
            ),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 5),
          ),
        );
      }
    }
  }

  void _navigateToMainIfReady() {
    if (_dataLoaded &&
        !_isFirstLaunch &&
        mounted &&
        !Provider.of<LanguageProvider>(context, listen: false).isLoading) {
      // Mark as not first launch
      SharedPreferences.getInstance().then((prefs) {
        prefs.setBool('first_launch', false);
      });

      // Navigate to main screen
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (context) => MainScreen()));
    }
  }

  // Proceed after language selection
  void _proceedToMainScreen() async {
    if (mounted) {
      setState(() {
        _isFirstLaunch = false;
      });
    }

    // Mark as not first launch
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('first_launch', false);

    _navigateToMainIfReady();
  }

  int min(int a, int b) => a < b ? a : b;

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Theme.of(context).primaryColor,
              Theme.of(context).primaryColor.withOpacity(0.8),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 32),
                  // App logo or icon
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.temple_hindu_rounded,
                      size: 80,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                  const SizedBox(height: 24),
                  // App title
                  Text(
                    AppStrings.get(
                      'app_name',
                      languageProvider.currentLanguage?.code ?? 'eng_Latn',
                    ),
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppStrings.get(
                      'app_tagline',
                      languageProvider.currentLanguage?.code ?? 'eng_Latn',
                    ),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                  const SizedBox(height: 48),

                  // Loading indicator or language selection based on state
                  if (_isLoading)
                    Column(
                      children: [
                        const CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _loadingMessage,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                          ),
                        ),
                      ],
                    )
                  else if (_isFirstLaunch)
                    // First launch - show language selection
                    Column(
                      children: [
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 24),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 10,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              Text(
                                AppStrings.get(
                                  'select_language',
                                  languageProvider.currentLanguage?.code ??
                                      'eng_Latn',
                                ),
                                style: Theme.of(
                                  context,
                                ).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).primaryColor,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                AppStrings.get(
                                  'choose_language_desc',
                                  languageProvider.currentLanguage?.code ??
                                      'eng_Latn',
                                ),
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                              const SizedBox(height: 24),
                              // Language selector
                              const LanguageSelector(showNativeNames: true),
                              const SizedBox(height: 24),
                              ElevatedButton(
                                onPressed: _proceedToMainScreen,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      Theme.of(context).primaryColor,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(double.infinity, 50),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Text(
                                  AppStrings.get(
                                    'continue',
                                    languageProvider.currentLanguage?.code ??
                                        'eng_Latn',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          AppStrings.get(
                            'change_language_later',
                            languageProvider.currentLanguage?.code ??
                                'eng_Latn',
                          ),
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }
}
