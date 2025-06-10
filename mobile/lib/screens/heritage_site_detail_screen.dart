import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/heritage_site.dart';
import '../providers/language_provider.dart';
import '../services/deep_link_manager.dart';
import '../services/heritage_site_service.dart';
import '../services/qr_code_generator.dart';
import '../theme/heritage_theme.dart';
import '../utils/map_launcher.dart';
import '../utils/strings.dart';
import '../widgets/cached_image_widget.dart';
import '../widgets/heritage_detail_sections/architecture_section.dart';
import '../widgets/heritage_detail_sections/deities_section.dart';
import '../widgets/heritage_detail_sections/faq_section.dart';
import '../widgets/heritage_detail_sections/history_section.dart';
import '../widgets/heritage_detail_sections/overview_section.dart';
import '../widgets/heritage_detail_sections/rituals_section.dart';
import '../widgets/heritage_detail_sections/significance_section.dart';
import '../widgets/heritage_detail_sections/visiting_info_section.dart';
import '../widgets/zoomable_scroll_view.dart';

class CollapsibleSection extends StatefulWidget {
  final String title;
  final Widget child;
  final IconData icon;
  final bool initiallyExpanded;

  const CollapsibleSection({
    super.key,
    required this.title,
    required this.child,
    required this.icon,
    this.initiallyExpanded = true,
  });

  @override
  State<CollapsibleSection> createState() => _CollapsibleSectionState();
}

class _CollapsibleSectionState extends State<CollapsibleSection>
    with SingleTickerProviderStateMixin {
  late bool _isExpanded;
  late AnimationController _animationController;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initiallyExpanded;
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );

    if (_isExpanded) {
      _animationController.value = 1.0;
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _toggleExpansion() {
    setState(() {
      _isExpanded = !_isExpanded;
      if (_isExpanded) {
        _animationController.forward();
      } else {
        _animationController.reverse();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.only(left: 24.0, right: 24.0, bottom: 12.0),
        child: Column(
          children: [
            InkWell(
              onTap: _toggleExpansion,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 24,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: HeritageTheme.secondary,
                  border: Border(
                    bottom: BorderSide(
                      color:
                          _isExpanded
                              ? HeritageTheme.tertiary.withOpacity(0.3)
                              : Colors.transparent,
                      width: 1,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(widget.icon, color: HeritageTheme.accent4),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.title,
                        style: HeritageTheme.headingSmall.copyWith(
                          color: HeritageTheme.accent4,
                        ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: _isExpanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: const Icon(
                        Icons.keyboard_arrow_down,
                        color: HeritageTheme.accent4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ClipRect(
              child: AnimatedBuilder(
                animation: _animation,
                builder: (context, child) {
                  return Align(heightFactor: _animation.value, child: child);
                },
                child: widget.child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HeritageSiteDetailScreen extends StatefulWidget {
  final HeritageSite site;
  final String? initialLanguageCode;
  final String? heroTag;

  const HeritageSiteDetailScreen({
    Key? key,
    required this.site,
    this.initialLanguageCode,
    this.heroTag,
  }) : super(key: key);

  @override
  State<HeritageSiteDetailScreen> createState() =>
      _HeritageSiteDetailScreenState();
}

class _HeritageSiteDetailScreenState extends State<HeritageSiteDetailScreen> {
  final ScrollController _scrollController = ScrollController();
  final double _imageHeight = 250.0;
  bool _showTitle = false;
  bool _isLoading = false;
  HeritageSite? _currentSite;
  final _heritageSiteService = HeritageSiteService();

  // Safe provider handling
  LanguageProvider? _languageProvider;
  bool _isProviderInitialized = false;

  // Cached strings for performance
  late Map<String, String> _cachedStrings;

  // Scroll throttling
  Timer? _scrollThrottleTimer;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _currentSite = widget.site;

    // If an initial language code was provided, load site data in that language
    if (widget.initialLanguageCode != null) {
      _loadSiteInLanguage(widget.initialLanguageCode!);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Safe way to access provider
    if (!_isProviderInitialized) {
      _languageProvider = Provider.of<LanguageProvider>(context, listen: false);
      _languageProvider?.addLanguageChangeListener(_onLanguageChanged);
      _isProviderInitialized = true;
      _cacheLocalizedStrings();
    }
  }

  void _cacheLocalizedStrings() {
    final keys = [
      'overview',
      'architecture',
      'deities',
      'saints',
      'religious_figures',
      'historical_figures',
      'mass_timings',
      'rituals',
      'history',
      'visiting_info',
      'significance',
      'faq',
      'disclaimer',
      'disclaimer_text',
      'back',
      'share',
      'qr_code',
      'navigate',
      'scan_to_view',
      'close',
      'share_qr_code',
    ];

    _cachedStrings = {};
    for (String key in keys) {
      _cachedStrings[key] = _getLocalizedString(key);
    }
  }

  Future<void> _loadSiteInLanguage(String languageCode) async {
    setState(() => _isLoading = true);

    try {
      final site = await _heritageSiteService.getSite(
        widget.site.id,
        languageCode: languageCode,
      );

      if (site != null && mounted) {
        setState(() => _currentSite = site);
      }
    } catch (e) {
      print('Error loading site in language $languageCode: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _scrollThrottleTimer?.cancel();

    // Safe cleanup
    if (_isProviderInitialized && _languageProvider != null) {
      _languageProvider!.removeLanguageChangeListener(_onLanguageChanged);
    }

    super.dispose();
  }

  void _onScroll() {
    // Throttle scroll events for performance
    _scrollThrottleTimer?.cancel();
    _scrollThrottleTimer = Timer(const Duration(milliseconds: 16), () {
      if (!mounted) return;

      final scrollOffset = _scrollController.offset;
      final shouldShowTitle = scrollOffset > 50;

      if (shouldShowTitle != _showTitle) {
        setState(() => _showTitle = shouldShowTitle);
      }
    });
  }

  String _getLocalizedString(String key) {
    final languageCode = _languageProvider?.currentLanguage?.code ?? 'eng_Latn';
    return AppStrings.get(key, languageCode);
  }

  void _onLanguageChanged() {
    if (_languageProvider != null && mounted) {
      final currentLangCode = _languageProvider!.currentLanguage?.code;
      if (currentLangCode != null) {
        _cacheLocalizedStrings(); // Recache strings
        _loadSiteInLanguage(currentLangCode);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final site = _currentSite ?? widget.site;

    return Scaffold(
      backgroundColor: Colors.white,
      body:
          _isLoading
              ? const Center(
                child: CircularProgressIndicator(color: HeritageTheme.primary),
              )
              : RepaintBoundary(
                child: ZoomableScrollView(
                  scrollController: _scrollController,
                  fixedHeaderHeight: _imageHeight,
                  fixedHeader: _buildSiteHeader(site),
                  childBuilder:
                      (scrollController) => CustomScrollView(
                        controller: scrollController,
                        physics: const BouncingScrollPhysics(),
                        slivers: [
                          // Empty space for the fixed header image
                          SliverToBoxAdapter(
                            child: SizedBox(height: _imageHeight),
                          ),

                          // Content sections
                          SliverList(
                            delegate: SliverChildListDelegate([
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(24),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.1),
                                      blurRadius: 10,
                                      offset: const Offset(0, -5),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  children: [
                                    // Handle
                                    Center(
                                      child: Container(
                                        margin: const EdgeInsets.only(
                                          top: 12,
                                          bottom: 12,
                                        ),
                                        width: 40,
                                        height: 5,
                                        decoration: BoxDecoration(
                                          color: HeritageTheme.neutral2
                                              .withOpacity(0.3),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                      ),
                                    ),

                                    // Site name
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 24.0,
                                        vertical: 16.0,
                                      ),
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          site.name,
                                          textAlign: TextAlign.left,
                                          style: HeritageTheme.headingLarge
                                              .copyWith(
                                                color: HeritageTheme.secondary,
                                              ),
                                        ),
                                      ),
                                    ),

                                    _buildDisclaimerSection(),

                                    // Overview Section - Always expanded
                                    _buildSection('overview', site),

                                    // Architecture Section
                                    _buildSection('architecture', site),

                                    // Deities Section
                                    _buildSection('deities', site),

                                    // Saints Section
                                    _buildSection('saints', site),

                                    // Historical Figures Section
                                    _buildSection('historical_figures', site),

                                    // Rituals Section
                                    _buildSection('rituals', site),

                                    // History Section
                                    _buildSection('history', site),

                                    // Visiting Info Section
                                    _buildSection('visiting_info', site),

                                    // Significance Section
                                    _buildSection('significance', site),

                                    // FAQ Section
                                    _buildSection('faq', site),

                                    const SizedBox(height: 80), // Space for FAB
                                  ],
                                ),
                              ),
                            ]),
                          ),
                        ],
                      ),
                ),
              ),
    );
  }

  Widget _buildSection(String type, HeritageSite site) {
    switch (type) {
      case 'overview':
        return CollapsibleSection(
          title: _cachedStrings['overview'] ?? 'Overview',
          icon: Icons.info_outlined,
          initiallyExpanded: true,
          child: Builder(builder: (context) => OverviewSection(site: site)),
        );

      case 'architecture':
        if (site.architecture.mainStructures.isEmpty) {
          return const SizedBox.shrink();
        }
        return CollapsibleSection(
          title: _cachedStrings['architecture'] ?? 'Architecture',
          icon: Icons.architecture_outlined,
          initiallyExpanded: false,
          child: Builder(builder: (context) => ArchitectureSection(site: site)),
        );

      case 'deities':
        if (site.deities.isEmpty) return const SizedBox.shrink();
        return CollapsibleSection(
          title: _cachedStrings['deities'] ?? 'Deities',
          icon: Icons.auto_awesome_outlined,
          initiallyExpanded: false,
          child: Builder(builder: (context) => DeitiesSection(site: site)),
        );

      case 'saints':
        if (site.saints.isEmpty) return const SizedBox.shrink();
        return CollapsibleSection(
          title:
              _cachedStrings[site.isChurch ? 'saints' : 'religious_figures'] ??
              'Saints',
          icon: Icons.person_outlined,
          initiallyExpanded: false,
          child: Builder(
            builder: (context) => DeitiesSection(site: site, showSaints: true),
          ),
        );

      case 'historical_figures':
        if (site.historicalFigures.isEmpty) return const SizedBox.shrink();
        return CollapsibleSection(
          title: _cachedStrings['historical_figures'] ?? 'Historical Figures',
          icon: Icons.history_edu_outlined,
          initiallyExpanded: false,
          child: Builder(
            builder:
                (context) =>
                    DeitiesSection(site: site, showHistoricalFigures: true),
          ),
        );

      case 'rituals':
        return CollapsibleSection(
          title:
              _cachedStrings[site.isChurch ? 'mass_timings' : 'rituals'] ??
              'Rituals',
          icon: Icons.access_alarms_outlined,
          initiallyExpanded: false,
          child: Builder(builder: (context) => RitualsSection(site: site)),
        );

      case 'history':
        return CollapsibleSection(
          title: _cachedStrings['history'] ?? 'History',
          icon: Icons.history_outlined,
          initiallyExpanded: false,
          child: Builder(builder: (context) => HistorySection(site: site)),
        );

      case 'visiting_info':
        return CollapsibleSection(
          title: _cachedStrings['visiting_info'] ?? 'Visiting Info',
          icon: Icons.info_outlined,
          initiallyExpanded: false,
          child: Builder(builder: (context) => VisitingInfoSection(site: site)),
        );

      case 'significance':
        return CollapsibleSection(
          title: _cachedStrings['significance'] ?? 'Significance',
          icon: Icons.star_rate_outlined,
          initiallyExpanded: false,
          child: Builder(builder: (context) => SignificanceSection(site: site)),
        );

      case 'faq':
        if (site.commonQueries.isEmpty) return const SizedBox.shrink();
        return CollapsibleSection(
          title: _cachedStrings['faq'] ?? 'FAQ',
          icon: Icons.question_answer_outlined,
          initiallyExpanded: false,
          child: Builder(builder: (context) => FAQSection(site: site)),
        );

      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildSiteHeader(HeritageSite site) {
    final uniqueHeroTag =
        widget.heroTag ??
        'site_image_${site.id}_detail_${hashCode}_${mounted ? 'mounted' : 'unmounted'}';
    return Stack(
      fit: StackFit.expand,
      children: [
        // Grey background as fallback
        Container(color: HeritageTheme.neutral2.withOpacity(0.2)),

        // Main site image with Hero animation
        Hero(
          tag: uniqueHeroTag,
          child: CachedImageWidget(
            siteId: site.id,
            imageName: 'main.jpg',
            fit: BoxFit.cover,
          ),
        ),

        // Top buttons row (back, share, QR, navigate)
        Positioned(
          top: MediaQuery.of(context).padding.top + 8,
          left: 16,
          right: 16,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Left group: Back, Share, QR
              Row(
                children: [
                  _iconButton(
                    Icons.arrow_back,
                    () => Navigator.pop(context),
                    _cachedStrings['back'] ?? 'Back',
                  ),
                  const SizedBox(width: 8),
                  _iconButton(
                    Icons.share,
                    () => DeepLinkManager().shareSite(site, context),
                    _cachedStrings['share'] ?? 'Share',
                  ),
                  const SizedBox(width: 8),
                  _iconButton(
                    Icons.qr_code,
                    () => _showQRCodeDialog(site),
                    _cachedStrings['qr_code'] ?? 'QR Code',
                  ),
                ],
              ),

              // Right: Navigate button
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: HeritageTheme.success,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: InkWell(
                  onTap:
                      () => launchMapsDirection(
                        site.location.latitude,
                        site.location.longitude,
                        site.name,
                      ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.navigation_outlined,
                        color: HeritageTheme.accent4,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _cachedStrings['navigate'] ?? 'Navigate',
                        style: HeritageTheme.labelMedium.copyWith(
                          color: HeritageTheme.accent4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Bottom-left badge
        Positioned(
          bottom: 16,
          left: 16,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: HeritageTheme.tertiaryMedium,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  HeritageTheme.getSiteIcon(site.type),
                  color: HeritageTheme.neutral1,
                  size: 14,
                ),
                const SizedBox(width: 6),
                Text(
                  _getLocalizedString(site.type),
                  style: HeritageTheme.labelSmall,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _iconButton(IconData icon, VoidCallback onTap, String tooltip) {
    return Container(
      decoration: BoxDecoration(
        color: HeritageTheme.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: IconButton(
        icon: Icon(icon, color: Colors.white),
        onPressed: onTap,
        tooltip: tooltip,
        iconSize: 20,
      ),
    );
  }

  void _showQRCodeDialog(HeritageSite site) {
    showDialog(
      context: context,
      builder:
          (context) => Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    site.name,
                    style: HeritageTheme.headingMedium,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 16),
                  QRCodeGenerator().generateQRCode(site, size: 250),
                  const SizedBox(height: 16),
                  Text(
                    _cachedStrings['scan_to_view'] ?? 'Scan to view',
                    style: HeritageTheme.bodyMedium.copyWith(
                      color: HeritageTheme.neutral2,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton.icon(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_outlined),
                          label: Text(_cachedStrings['close'] ?? 'Close'),
                          style: TextButton.styleFrom(
                            foregroundColor: HeritageTheme.neutral2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(context).pop();
                            QRCodeGenerator().shareQRCode(site, context);
                          },
                          icon: const Icon(Icons.share_outlined),
                          label: Text(
                            _cachedStrings['share_qr_code'] ?? 'Share QR',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: HeritageTheme.primary,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
    );
  }

  Widget _buildDisclaimerSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: HeritageTheme.primaryDark, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header section with dark background
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: HeritageTheme.primaryDark,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(11),
                  topRight: Radius.circular(11),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _cachedStrings['disclaimer'] ?? 'Disclaimer',
                    style: HeritageTheme.labelMedium.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),

            // Body section with white background
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(11),
                  bottomRight: Radius.circular(11),
                ),
              ),
              child: Text(
                _cachedStrings['disclaimer_text'] ?? 'Disclaimer text',
                style: HeritageTheme.bodyMedium.copyWith(
                  color: HeritageTheme.neutral2,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
