import 'package:flutter/material.dart';

class SplashScreen extends StatefulWidget {
  final String initializationStatus;
  final double? loadingProgress;

  const SplashScreen({
    Key? key,
    this.initializationStatus = '',
    this.loadingProgress,
  }) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _mainController;
  late AnimationController _languageController;

  late Animation<double> _logoAnimation;
  late Animation<double> _textAnimation1;
  late Animation<double> _textAnimation2;
  late Animation<double> _textAnimation3;

  // Language character animations
  late List<AnimationController> _characterControllers;
  late List<Animation<Offset>> _characterPositions;
  late List<Animation<double>> _characterOpacities;

  // Language data
  final List<Map<String, dynamic>> _languages = [
    {'code': 'eng_Latn', 'char': 'A'},
    {'code': 'hin_Deva', 'char': 'अ'},
    {'code': 'tam_Taml', 'char': 'அ'},
    {'code': 'tel_Telu', 'char': 'అ'},
    {'code': 'kan_Knda', 'char': 'ಕ'},
    {'code': 'mal_Mlym', 'char': 'മ'},
    {'code': 'mar_Deva', 'char': 'म'},
    {'code': 'ben_Beng', 'char': 'ব'},
    {'code': 'guj_Gujr', 'char': 'ગ'},
    {'code': 'urd_Arab', 'char': 'ا'},
  ];

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _startAnimation();
  }

  void _setupAnimations() {
    // Main animation controller for logo and texts
    _mainController = AnimationController(
      duration: const Duration(milliseconds: 3000),
      vsync: this,
    );

    // Language characters controller
    _languageController = AnimationController(
      duration: const Duration(milliseconds: 5000),
      vsync: this,
    );

    // Logo animation - appears first
    _logoAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.0, 0.3, curve: Curves.easeOut),
      ),
    );

    // Text animations - staggered appearance
    _textAnimation1 = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.2, 0.5, curve: Curves.easeOut),
      ),
    );

    _textAnimation2 = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.4, 0.7, curve: Curves.easeOut),
      ),
    );

    _textAnimation3 = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainController,
        curve: const Interval(0.6, 0.9, curve: Curves.easeOut),
      ),
    );

    // Setup individual character animations
    _characterControllers = [];
    _characterPositions = [];
    _characterOpacities = [];

    for (int i = 0; i < _languages.length; i++) {
      final controller = AnimationController(
        duration: Duration(milliseconds: 800 + (i * 200)),
        vsync: this,
      );
      _characterControllers.add(controller);

      // Calculate positions for characters around the screen
      final position = _getCharacterPosition(i);

      _characterPositions.add(
        Tween<Offset>(
          begin: Offset(
            position.dx + 0.5,
            position.dy + 0.5,
          ), // Start from center
          end: position,
        ).animate(
          CurvedAnimation(parent: controller, curve: Curves.elasticOut),
        ),
      );

      _characterOpacities.add(
        Tween<double>(begin: 0.0, end: 0.5).animate(
          CurvedAnimation(
            parent: controller,
            curve: const Interval(0.0, 0.6, curve: Curves.easeIn),
          ),
        ),
      );
    }
  }

  Offset _getCharacterPosition(int index) {
    // Define specific positions for each character to avoid overlap
    // Based on the Figma design positions
    final positions = [
      const Offset(0.06, 0.16), // A - top left
      const Offset(0.196, 0.04), // अ - top center-left
      const Offset(0.468, 0.11), // அ - top right area
      const Offset(0.697, 0.03), // అ - top right
      const Offset(0.77, 0.18), // ಕ - right side
      const Offset(0.06, 0.8), // മ - bottom left
      const Offset(0.27, 0.86), // म - bottom center-left
      const Offset(0.48, 0.78), // ব - bottom center
      const Offset(0.58, 0.89), // ગ - bottom center-right
      const Offset(0.79, 0.82), // ا - bottom right
    ];

    return positions[index % positions.length];
  }

  void _startAnimation() {
    // Start main animation first
    _mainController.forward();

    // Start character animations with delays
    Future.delayed(const Duration(milliseconds: 800), () {
      for (int i = 0; i < _characterControllers.length; i++) {
        Future.delayed(Duration(milliseconds: i * 150), () {
          if (mounted) {
            _characterControllers[i].forward();
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _mainController.dispose();
    _languageController.dispose();
    for (final controller in _characterControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF5E9), // tertiaryLight
      body: Stack(
        children: [
          // Animated language characters
          ..._buildLanguageCharacters(),

          // Main content
          Center(
            child: AnimatedBuilder(
              animation: _mainController,
              builder: (context, child) {
                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Logo with fade-in animation
                    Opacity(
                      opacity: _logoAnimation.value,
                      child: Transform.scale(
                        scale: 0.8 + (0.2 * _logoAnimation.value),
                        child: Image.asset(
                          'assets/images/logos/vertical.png',
                          width: 160,
                          height: 160,
                        ),
                      ),
                    ),

                    const SizedBox(height: 36),

                    // Feature texts with staggered animation
                    _buildFeatureChip(
                      'Explore Heritage Sites Across India',
                      Icons.search_outlined,
                      _textAnimation1.value,
                      const Color(0xFFA67559), // secondary
                    ),

                    const SizedBox(height: 8),

                    _buildFeatureChip(
                      'Covering All Regions of India',
                      Icons.location_on_outlined,
                      _textAnimation2.value,
                      const Color(0xFFC09680), // secondaryMedium
                    ),

                    const SizedBox(height: 8),

                    _buildFeatureChip(
                      'Available in 10 Languages',
                      Icons.translate_outlined,
                      _textAnimation3.value,
                      const Color(0xFFC09680), // secondaryMedium
                    ),
                  ],
                );
              },
            ),
          ),

          // Loading progress and status
          if (widget.loadingProgress != null)
            Positioned(
              bottom: 80,
              left: 40,
              right: 40,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: widget.loadingProgress,
                  backgroundColor: const Color(0xFFD3AA94).withOpacity(0.3),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFFA67559),
                  ),
                  minHeight: 8,
                ),
              ),
            ),

          if (widget.initializationStatus.isNotEmpty)
            Positioned(
              bottom: 50,
              left: 0,
              right: 0,
              child: Center(
                child: Text(
                  widget.initializationStatus,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFFA67559),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildLanguageCharacters() {
    return List.generate(_languages.length, (index) {
      return AnimatedBuilder(
        animation: _characterControllers[index],
        builder: (context, child) {
          return Positioned.fill(
            child: Align(
              alignment: Alignment(
                _characterPositions[index].value.dx * 2 - 1,
                _characterPositions[index].value.dy * 2 - 1,
              ),
              child: Opacity(
                opacity: _characterOpacities[index].value,
                child: Container(
                  width: 65,
                  height: 65,
                  decoration: const BoxDecoration(
                    color: Color(0xFF598AA6), // primaryLight
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      _languages[index]['char'],
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
    });
  }

  Widget _buildFeatureChip(
    String text,
    IconData icon,
    double opacity,
    Color color,
  ) {
    return Opacity(
      opacity: opacity,
      child: Transform.translate(
        offset: Offset(0, 20 * (1 - opacity)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: Colors.white),
              const SizedBox(width: 12),
              Text(
                text,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.02,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
