import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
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
  final int initialTabIndex;

  const MainScreenWithBottomNav({Key? key, this.initialTabIndex = 0})
    : super(key: key);

  @override
  _MainScreenWithBottomNavState createState() =>
      _MainScreenWithBottomNavState();
}

class _MainScreenWithBottomNavState extends State<MainScreenWithBottomNav> {
  final _heritageSiteService = HeritageSiteService();
  final _networkService = NetworkService();
  bool _hasScrolled = false;

  late int _selectedIndex;
  bool _showLoadingOverlay = true;
  bool _isOffline = false;

  // Loading progress
  double _loadingProgress = 0.0;
  String _loadingMessage = "Loading data...";
  Timer? _progressTimer;

  // Store provider reference
  LanguageProvider? _languageProvider;
  bool _isProviderInitialized = false;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialTabIndex;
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

  void _onItemTapped(int index) {
    // Only update if it's actually a different tab
    if (_selectedIndex != index) {
      setState(() {
        _selectedIndex = index;
      });
    }
  }

  // Updated method to handle menu navigation without rebuilds
  void _navigateToTab(int index) {
    // Only update if it's actually a different tab
    if (_selectedIndex != index) {
      setState(() {
        _selectedIndex = index;
      });
    }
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
      backgroundColor: Colors.white,
      // White background for body
      drawer: HeritageBurgerMenu(
        currentTabIndex: _selectedIndex, // Pass current tab index
        onNavigate: _navigateToTab, // Pass the navigation callback
      ),
      appBar: AppBar(
        backgroundColor: HeritageTheme.tertiaryLight,
        elevation: 1,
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
                  icon: Icon(Icons.menu, color: HeritageTheme.secondary),
                  onPressed: () => Scaffold.of(context).openEndDrawer(),
                ),
          ),
        ],
      ),
      // Use endDrawer instead of drawer for right-side menu
      endDrawer: HeritageBurgerMenu(
        currentTabIndex: _selectedIndex, // Pass current tab index here too
        onNavigate: _navigateToTab,
      ),
      body: SafeArea(
        bottom: false,
        child: NotificationListener<ScrollNotification>(
          onNotification: (scrollNotification) {
            // FIXED: Defer setState to avoid build-during-build errors
            final newScrollState = scrollNotification.metrics.pixels > 0;
            if (_hasScrolled != newScrollState) {
              SchedulerBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  setState(() {
                    _hasScrolled = newScrollState;
                  });
                }
              });
            }
            return false;
          },
          child: Column(
            children: [
              // Fixed gap with shadow
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 12.0,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow:
                      _hasScrolled
                          ? [
                            BoxShadow(
                              color: HeritageTheme.primaryDark.withOpacity(
                                0.05,
                              ),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ]
                          : [
                            BoxShadow(
                              color: HeritageTheme.primaryDark.withOpacity(
                                0.05,
                              ),
                              blurRadius: 2,
                              offset: const Offset(0, 1),
                            ),
                          ],
                ),
              ),
              // Content with explicit constraints
              Expanded(
                child: Container(
                  color: Colors.white,
                  child: IndexedStack(
                    index: _selectedIndex,
                    children: [
                      HomeTabScreen(),
                      RegionalBrowseScreen(initialSiteType: 'all'),
                      NearMeTabScreen(),
                      LanguageSettingsScreen(),
                    ],
                  ),
                ),
              ),
            ],
          ),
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
            _buildNavItem(0, Icons.home_outlined, _getLocalizedString("home")),
            _buildNavItem(
              1,
              Icons.explore_outlined,
              _getLocalizedString("regions"),
            ),
            _buildNavItem(
              2,
              Icons.near_me_outlined,
              _getLocalizedString("near_me"),
            ),
            _buildNavItem(
              3,
              Icons.translate_outlined,
              _getLocalizedString("language"),
            ),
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
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color:
                    isSelected ? HeritageTheme.secondary : HeritageTheme.info,
                size: 24, // Reduced from 28
              ),
              const SizedBox(height: 2), // Small gap between icon and text
              Text(
                label,
                style: HeritageTheme.labelSmall.copyWith(
                  color:
                      isSelected ? HeritageTheme.secondary : HeritageTheme.info,
                  fontSize: 10, // Reduced from 12
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
