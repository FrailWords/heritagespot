import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/language_provider.dart';
import '../screens/regional_browse_screen.dart';
import '../screens/splash_screen.dart';
import '../services/heritage_site_service.dart';
import '../services/network_service.dart';
import '../theme/heritage_theme.dart';
import '../utils/strings.dart';
import '../widgets/heritage_burger_menu.dart';
import 'home_tab_screen.dart';
import 'language_settings.dart';
import 'near_me_tab_screen.dart';

class MainScreenWithBottomNav extends StatefulWidget {
  @override
  _MainScreenWithBottomNavState createState() =>
      _MainScreenWithBottomNavState();
}

class _MainScreenWithBottomNavState extends State<MainScreenWithBottomNav> {
  final _heritageSiteService = HeritageSiteService();
  final _networkService = NetworkService();

  int _selectedIndex = 0;
  bool _showLoadingOverlay = true;
  bool _isOffline = false;

  // Loading progress
  double _loadingProgress = 0.0;
  String _loadingMessage = "Loading data...";
  Timer? _progressTimer;

  // Store provider reference
  LanguageProvider? _languageProvider;
  bool _isProviderInitialized = false;

  void _onItemTapped(int index) {
    // Only update if it's actually a different tab
    if (_selectedIndex != index) {
      setState(() {
        _selectedIndex = index;
      });
    }
  }

  // Add this method to handle menu navigation without rebuilds
  void _navigateToTab(int index) {
    // Only update if it's actually a different tab
    if (_selectedIndex != index) {
      setState(() {
        _selectedIndex = index;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _startLoadingAnimation();
    _checkConnectivity();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (!_isProviderInitialized) {
      _languageProvider = Provider.of<LanguageProvider>(context, listen: false);
      _languageProvider?.addLanguageChangeListener(_onLanguageChanged);
      _isProviderInitialized = true;
      _loadInitialData();
    }
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    if (_isProviderInitialized && _languageProvider != null) {
      _languageProvider!.removeLanguageChangeListener(_onLanguageChanged);
    }
    super.dispose();
  }

  void _checkConnectivity() async {
    final isConnected = await _networkService.isConnected();
    setState(() {
      _isOffline = !isConnected;
    });

    _networkService.connectivityStream.listen((result) {
      setState(() {
        _isOffline = result == ConnectivityResult.none;
      });
    });
  }

  void _startLoadingAnimation() {
    _progressTimer = Timer.periodic(Duration(milliseconds: 100), (timer) {
      if (_loadingProgress < 0.85) {
        double increment = 0.01;
        if (_loadingProgress > 0.7) {
          increment = 0.005;
        } else if (_loadingProgress > 0.5) {
          increment = 0.008;
        }

        setState(() {
          _loadingProgress += increment;
          if (_loadingProgress < 0.3) {
            _loadingMessage = "Loading languages...";
          } else if (_loadingProgress < 0.6) {
            _loadingMessage = "Processing heritage sites...";
          } else if (_loadingProgress < 0.85) {
            _loadingMessage = "Preparing view...";
          }
        });
      } else {
        timer.cancel();
      }
    });
  }

  Future<void> _loadInitialData() async {
    try {
      // Initial data loading logic here if needed
      await Future.delayed(Duration(milliseconds: 500)); // Simulate loading
    } catch (e) {
      print('Error in initial data load: $e');
    } finally {
      if (mounted) {
        setState(() {
          _loadingProgress = 1.0;
        });

        _progressTimer?.cancel();

        Future.delayed(Duration(milliseconds: 500), () {
          if (mounted) {
            setState(() {
              _showLoadingOverlay = false;
            });
          }
        });
      }
    }
  }

  String _getLocalizedString(String key) {
    final languageCode = _languageProvider?.currentLanguage?.code ?? 'eng_Latn';
    return AppStrings.get(key, languageCode);
  }

  void _onLanguageChanged() {
    final newLanguage = _languageProvider?.currentLanguage?.code ?? 'eng_Latn';
    _heritageSiteService.clearSearchCache();
    // Language change will be handled by individual tab screens
  }

  @override
  Widget build(BuildContext context) {
    if (_showLoadingOverlay) {
      return SplashScreen(
        initializationStatus: _loadingMessage,
        loadingProgress: _loadingProgress,
      );
    }

    return Scaffold(
      backgroundColor: Colors.white, // White background for body
      drawer: HeritageBurgerMenu(
        onNavigate: _navigateToTab, // Pass the navigation callback
      ),
      appBar: AppBar(
        backgroundColor: HeritageTheme.tertiaryLight,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Image.asset(
              'assets/images/logos/horizontal.png',
              height: 40,
              fit: BoxFit.contain,
            ),
          ],
        ),
        actions: [
          Builder(
            builder:
                (context) => IconButton(
                  icon: Icon(
                    Icons.menu,
                    color: HeritageTheme.secondary, // Brown hamburger icon
                  ),
                  onPressed: () => Scaffold.of(context).openEndDrawer(),
                ),
          ),
        ],
      ),
      // Use endDrawer instead of drawer for right-side menu
      endDrawer: HeritageBurgerMenu(onNavigate: _navigateToTab),
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            // Home screen
            HomeTabScreen(),

            // Regions screen
            RegionalBrowseScreen(initialSiteType: 'all'),

            // Near Me screen
            NearMeTabScreen(),

            // Language screen
            LanguageSettingsScreen(),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        height: 80,
        decoration: BoxDecoration(
          color: HeritageTheme.tertiaryLight,
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 4,
              offset: Offset(0, -1),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(0, Icons.home, 'Home'),
            _buildNavItem(1, Icons.explore, 'Regions'),
            _buildNavItem(2, Icons.near_me, 'Near Me'),
            _buildNavItem(3, Icons.translate, 'Language'),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final bool isSelected = _selectedIndex == index;
    return Expanded(
      child: InkWell(
        onTap: () => _onItemTapped(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color:
                  isSelected
                      ? HeritageTheme.secondary
                      : HeritageTheme.neutral2, // Brown when selected
              size: 28,
            ),
            Text(
              label,
              style: HeritageTheme.labelSmall.copyWith(
                color:
                    isSelected
                        ? HeritageTheme.secondary
                        : HeritageTheme.neutral2, // Brown when selected
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
