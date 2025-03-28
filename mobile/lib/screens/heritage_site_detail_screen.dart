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
import '../widgets/zoomable_scroll_view.dart';

// New widget for collapsible sections
class CollapsibleSection extends StatefulWidget {
  final String title;
  final Widget child;
  final IconData icon;
  final Color color;
  final bool initiallyExpanded;

  const CollapsibleSection({
    super.key,
    required this.title,
    required this.child,
    required this.icon,
    required this.color,
    this.initiallyExpanded = true,
  });

  @override
  State<CollapsibleSection> createState() => _CollapsibleSectionState();
}

class _CollapsibleSectionState extends State<CollapsibleSection> {
  late bool _isExpanded;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initiallyExpanded;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: () {
            setState(() {
              _isExpanded = !_isExpanded;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
            decoration: BoxDecoration(
              color: widget.color.withOpacity(0.1),
              border: Border(
                bottom: BorderSide(
                  color:
                      _isExpanded
                          ? widget.color.withOpacity(0.3)
                          : Colors.transparent,
                  width: 1,
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(widget.icon, color: widget.color),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: widget.color,
                    ),
                  ),
                ),
                Icon(
                  _isExpanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  color: widget.color,
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 150), // Faster animation
          curve: Curves.easeInOut, // Smoother curve
          child: _isExpanded ? widget.child : const SizedBox(height: 0),
        ),
      ],
    );
  }
}

class SectionInfo {
  final String id;
  final String title;
  final IconData icon;
  final Color color;
  final GlobalKey key = GlobalKey();

  SectionInfo({
    required this.id,
    required this.title,
    required this.icon,
    required this.color,
  });
}

class HeritageSiteDetailScreen extends StatefulWidget {
  final HeritageSite site;
  final String? initialLanguageCode;

  const HeritageSiteDetailScreen({
    Key? key,
    required this.site,
    this.initialLanguageCode,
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

  // Define section keys for quick navigation
  late List<SectionInfo> _sections;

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
    }

    // Initialize sections after dependencies are available
    final site = _currentSite ?? widget.site;
    final siteColor = HeritageTheme.getSiteColor(site.type);

    _sections = [
      SectionInfo(
        id: 'overview',
        title: _getLocalizedString('overview'),
        icon: Icons.info_outline,
        color: HeritageTheme.primary,
      ),
      SectionInfo(
        id: 'architecture',
        title: _getLocalizedString('architecture'),
        icon: Icons.architecture,
        color: HeritageTheme.info,
      ),

      if (site.deities.isNotEmpty)
        SectionInfo(
          id: 'deities',
          title: _getLocalizedString('deities'),
          icon: Icons.auto_awesome,
          color: HeritageTheme.templeColor,
        ),
      if (site.saints.isNotEmpty)
        SectionInfo(
          id: 'religious_figures',
          title: _getLocalizedString(
            site.isChurch ? 'saints' : 'religious_figures',
          ),
          icon: Icons.person,
          color: siteColor,
        ),
      if (site.historicalFigures.isNotEmpty)
        SectionInfo(
          id: 'historical_figures',
          title: _getLocalizedString('historical_figures'),
          icon: Icons.history_edu,
          color: siteColor,
        ),

      SectionInfo(
        id: 'rituals',
        title: _getLocalizedString(site.isChurch ? 'mass_timings' : 'rituals'),
        icon: site.isChurch ? Icons.church : Icons.schedule,
        color: HeritageTheme.warning,
      ),
      SectionInfo(
        id: 'history',
        title: _getLocalizedString('history'),
        icon: Icons.history,
        color: HeritageTheme.warning,
      ),
      SectionInfo(
        id: 'visiting_info',
        title: _getLocalizedString('visiting_info'),
        icon: Icons.info,
        color: HeritageTheme.info,
      ),
      SectionInfo(
        id: 'special_features',
        title: _getLocalizedString('special_features'),
        icon: Icons.star,
        color: HeritageTheme.warning,
      ),
      SectionInfo(
        id: 'significance',
        title: _getLocalizedString('significance'),
        icon: Icons.star_rate,
        color: HeritageTheme.primary,
      ),
      SectionInfo(
        id: 'faq',
        title: _getLocalizedString('faq'),
        icon: Icons.question_answer,
        color: HeritageTheme.primary,
      ),
    ];
  }

  Future<void> _loadSiteInLanguage(String languageCode) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final site = await _heritageSiteService.getSite(
        widget.site.id,
        languageCode: languageCode,
      );

      if (site != null && mounted) {
        setState(() {
          _currentSite = site;
        });
      }
    } catch (e) {
      print('Error loading site in language $languageCode: $e');
      // If there's an error, keep using the current site
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();

    // Safe cleanup
    if (_isProviderInitialized && _languageProvider != null) {
      _languageProvider!.removeLanguageChangeListener(_onLanguageChanged);
    }

    super.dispose();
  }

  void _onScroll() {
    // Calculate when to show the title based on scroll position
    final scrollOffset = _scrollController.offset;
    final shouldShowTitle = scrollOffset > 50;

    if (shouldShowTitle != _showTitle) {
      setState(() {
        _showTitle = shouldShowTitle;
      });
    }
  }

  // Helper method to get localized strings
  String _getLocalizedString(String key) {
    final languageCode = _languageProvider?.currentLanguage?.code ?? 'eng_Latn';
    return AppStrings.get(key, languageCode);
  }

  // Handle language change
  void _onLanguageChanged() {
    if (_languageProvider != null && mounted) {
      final currentLangCode = _languageProvider!.currentLanguage?.code;
      if (currentLangCode != null) {
        _loadSiteInLanguage(currentLangCode);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Get current site data
    final site = _currentSite ?? widget.site;

    // Get the site-specific colors and icons
    final siteTypeColor = HeritageTheme.getSiteColor(site.type);

    return Scaffold(
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : ZoomableScrollView(
                scrollController: _scrollController,
                fixedHeaderHeight: _imageHeight,
                fixedHeader: _buildSiteHeader(site, context),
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
                            // White card that holds all content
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
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Pill handle at top of container
                                  Center(
                                    child: Container(
                                      margin: const EdgeInsets.only(
                                        top: 12,
                                        bottom: 12,
                                      ),
                                      width: 40,
                                      height: 5,
                                      decoration: BoxDecoration(
                                        color: Colors.grey[300],
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),

                                  // Overview Section - Always expanded
                                  CollapsibleSection(
                                    title: _getLocalizedString('overview'),
                                    icon: Icons.info_outline,
                                    color: HeritageTheme.primary,
                                    key:
                                        _sections
                                            .firstWhere(
                                              (s) => s.id == 'overview',
                                            )
                                            .key,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 24.0,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const SizedBox(height: 16),
                                          Text(
                                            site.name,
                                            style: HeritageTheme.headingLarge,
                                          ),
                                          const SizedBox(height: 16),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                site.brief,
                                                style: HeritageTheme.bodyLarge
                                                    .copyWith(height: 1.5),
                                              ),
                                              const SizedBox(height: 16),
                                              // Show additional significance if available
                                              if (site
                                                      .allSignificanceFields
                                                      .entries
                                                      .length >
                                                  1)
                                                Container(
                                                  padding: const EdgeInsets.all(
                                                    12,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: HeritageTheme.info
                                                        .withOpacity(0.1),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          12,
                                                        ),
                                                    border: Border.all(
                                                      color: HeritageTheme.info
                                                          .withOpacity(0.3),
                                                      width: 1,
                                                    ),
                                                  ),
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Row(
                                                        children: [
                                                          Icon(
                                                            Icons.info_outline,
                                                            color:
                                                                HeritageTheme
                                                                    .info,
                                                            size: 18,
                                                          ),
                                                          const SizedBox(
                                                            width: 8,
                                                          ),
                                                          Text(
                                                            _getLocalizedString(
                                                              'also_known_for',
                                                            ),
                                                            style: TextStyle(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              color:
                                                                  HeritageTheme
                                                                      .info,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                      const SizedBox(height: 8),
                                                      ...site
                                                          .allSignificanceFields
                                                          .entries
                                                          .where(
                                                            (entry) =>
                                                                entry.value !=
                                                                    site.brief &&
                                                                entry
                                                                    .value
                                                                    .isNotEmpty,
                                                          )
                                                          .take(
                                                            2,
                                                          ) // Show at most 2 additional significance descriptions
                                                          .map(
                                                            (entry) => Padding(
                                                              padding:
                                                                  const EdgeInsets.only(
                                                                    bottom: 8,
                                                                  ),
                                                              child: Row(
                                                                crossAxisAlignment:
                                                                    CrossAxisAlignment
                                                                        .start,
                                                                children: [
                                                                  Padding(
                                                                    padding:
                                                                        const EdgeInsets.only(
                                                                          top:
                                                                              4,
                                                                        ),
                                                                    child: Icon(
                                                                      _getSignificanceIcon(
                                                                        entry
                                                                            .key,
                                                                      ),
                                                                      size: 14,
                                                                      color: _getSignificanceColor(
                                                                        entry
                                                                            .key,
                                                                      ),
                                                                    ),
                                                                  ),
                                                                  const SizedBox(
                                                                    width: 8,
                                                                  ),
                                                                  Expanded(
                                                                    child: RichText(
                                                                      text: TextSpan(
                                                                        children: [
                                                                          TextSpan(
                                                                            text: () {
                                                                              String label = _getLocalizedString(entry.key);
                                                                              if (label.isNotEmpty) {
                                                                                label = label[0].toUpperCase() + label.substring(1);
                                                                              }
                                                                              return "$label: ";
                                                                            }(),
                                                                            style: TextStyle(
                                                                              fontWeight: FontWeight.bold,
                                                                              color: HeritageTheme.textDark,
                                                                            ),
                                                                          ),
                                                                          TextSpan(
                                                                            text:
                                                                                entry.value.length >
                                                                                        150
                                                                                    ? '${entry.value.substring(0, 150)}...'
                                                                                    : entry.value,
                                                                            style: TextStyle(
                                                                              color:
                                                                                  HeritageTheme.textMedium,
                                                                            ),
                                                                          ),
                                                                        ],
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                          )
                                                          .toList(),
                                                      if (site
                                                              .allSignificanceFields
                                                              .entries
                                                              .where(
                                                                (entry) =>
                                                                    entry.value !=
                                                                        site.brief &&
                                                                    entry
                                                                        .value
                                                                        .isNotEmpty,
                                                              )
                                                              .length >
                                                          2)
                                                        GestureDetector(
                                                          onTap: () {
                                                            // Scroll to significance section
                                                            Scrollable.ensureVisible(
                                                              _sections
                                                                  .firstWhere(
                                                                    (s) =>
                                                                        s.id ==
                                                                        'significance',
                                                                  )
                                                                  .key
                                                                  .currentContext!,
                                                              duration:
                                                                  const Duration(
                                                                    milliseconds:
                                                                        500,
                                                                  ),
                                                              curve:
                                                                  Curves
                                                                      .easeInOut,
                                                            );
                                                          },
                                                          child: Padding(
                                                            padding:
                                                                const EdgeInsets.only(
                                                                  top: 8,
                                                                ),
                                                            child: Row(
                                                              mainAxisAlignment:
                                                                  MainAxisAlignment
                                                                      .end,
                                                              children: [
                                                                Text(
                                                                  _getLocalizedString(
                                                                    'see_more',
                                                                  ),
                                                                  style: TextStyle(
                                                                    color:
                                                                        HeritageTheme
                                                                            .primary,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w500,
                                                                  ),
                                                                ),
                                                                const SizedBox(
                                                                  width: 4,
                                                                ),
                                                                Icon(
                                                                  Icons
                                                                      .arrow_forward,
                                                                  size: 16,
                                                                  color:
                                                                      HeritageTheme
                                                                          .primary,
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 16),
                                          _buildLocationInfo(site),
                                          const SizedBox(height: 16),
                                          _buildNearbyLandmarks(site),
                                          const SizedBox(height: 16),
                                        ],
                                      ),
                                    ),
                                  ),

                                  _buildDisclaimerSection(),

                                  // Architecture Section
                                  CollapsibleSection(
                                    title: _getLocalizedString('architecture'),
                                    icon: Icons.architecture,
                                    color: HeritageTheme.info,
                                    key:
                                        _sections
                                            .firstWhere(
                                              (s) => s.id == 'architecture',
                                            )
                                            .key,
                                    initiallyExpanded: false,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 24.0,
                                        vertical: 16.0,
                                      ),
                                      child: _buildArchitectureContent(site),
                                    ),
                                  ),

                                  // Conditional sections based on site type
                                  if (site.deities.isNotEmpty)
                                    CollapsibleSection(
                                      title: _getLocalizedString('deities'),
                                      icon: Icons.auto_awesome,
                                      color: siteTypeColor,
                                      key:
                                          _sections
                                              .firstWhere(
                                                (s) => s.id == 'deities',
                                              )
                                              .key,
                                      initiallyExpanded: false,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 24.0,
                                          vertical: 16.0,
                                        ),
                                        child: Column(
                                          children:
                                              site.deities
                                                  .map(
                                                    (deity) => _buildDeityCard(
                                                      deity,
                                                      siteTypeColor,
                                                    ),
                                                  )
                                                  .toList(),
                                        ),
                                      ),
                                    ),

                                  if (site.saints.isNotEmpty)
                                    CollapsibleSection(
                                      title: _getLocalizedString(
                                        site.isChurch
                                            ? 'saints'
                                            : 'religious_figures',
                                      ),
                                      icon: Icons.person,
                                      color: siteTypeColor,
                                      key:
                                          _sections
                                              .firstWhere(
                                                (s) =>
                                                    s.id == 'religious_figures',
                                              )
                                              .key,
                                      initiallyExpanded: false,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 24.0,
                                          vertical: 16.0,
                                        ),
                                        child: Column(
                                          children:
                                              site.saints
                                                  .map(
                                                    (saint) => _buildSaintCard(
                                                      saint,
                                                      site.type,
                                                    ),
                                                  )
                                                  .toList(),
                                        ),
                                      ),
                                    ),

                                  if (site.historicalFigures.isNotEmpty)
                                    CollapsibleSection(
                                      title: _getLocalizedString(
                                        'historical_figures',
                                      ),
                                      icon: Icons.history_edu,
                                      color: siteTypeColor,
                                      key:
                                          _sections
                                              .firstWhere(
                                                (s) =>
                                                    s.id ==
                                                    'historical_figures',
                                              )
                                              .key,
                                      initiallyExpanded: false,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 24.0,
                                          vertical: 16.0,
                                        ),
                                        child: Column(
                                          children:
                                              site.historicalFigures
                                                  .map(
                                                    (figure) =>
                                                        _buildHistoricalFigureCard(
                                                          figure,
                                                          site.type,
                                                        ),
                                                  )
                                                  .toList(),
                                        ),
                                      ),
                                    ),

                                  // Rituals Section
                                  CollapsibleSection(
                                    title: _getLocalizedString(
                                      site.isChurch
                                          ? 'mass_timings'
                                          : 'rituals',
                                    ),
                                    icon:
                                        site.isChurch
                                            ? Icons.church
                                            : Icons.schedule,
                                    color: HeritageTheme.warning,
                                    key:
                                        _sections
                                            .firstWhere(
                                              (s) => s.id == 'rituals',
                                            )
                                            .key,
                                    initiallyExpanded: false,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 24.0,
                                        vertical: 16.0,
                                      ),
                                      child: _buildRitualsContent(site),
                                    ),
                                  ),

                                  // History Section
                                  CollapsibleSection(
                                    title: _getLocalizedString('history'),
                                    icon: Icons.history,
                                    color: HeritageTheme.warning,
                                    key:
                                        _sections
                                            .firstWhere(
                                              (s) => s.id == 'history',
                                            )
                                            .key,
                                    initiallyExpanded: false,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 24.0,
                                        vertical: 16.0,
                                      ),
                                      child: _buildHistoryContent(site),
                                    ),
                                  ),

                                  // Visiting Info Section
                                  CollapsibleSection(
                                    title: _getLocalizedString('visiting_info'),
                                    icon: Icons.info,
                                    color: HeritageTheme.info,
                                    key:
                                        _sections
                                            .firstWhere(
                                              (s) => s.id == 'visiting_info',
                                            )
                                            .key,
                                    initiallyExpanded: false,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 24.0,
                                        vertical: 16.0,
                                      ),
                                      child: _buildVisitingInfoContent(site),
                                    ),
                                  ),

                                  // Special Features Section
                                  CollapsibleSection(
                                    title: _getLocalizedString(
                                      'special_features',
                                    ),
                                    icon: Icons.star,
                                    color: HeritageTheme.warning,
                                    key:
                                        _sections
                                            .firstWhere(
                                              (s) => s.id == 'special_features',
                                            )
                                            .key,
                                    initiallyExpanded: false,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 24.0,
                                        vertical: 16.0,
                                      ),
                                      child: _buildSpecialFeaturesContent(site),
                                    ),
                                  ),

                                  CollapsibleSection(
                                    title: _getLocalizedString('significance'),
                                    icon: Icons.wb_sunny,
                                    color: HeritageTheme.primary,
                                    key: _sections
                                        .firstWhere(
                                          (s) => s.id == 'significance',
                                    )
                                        .key,
                                    initiallyExpanded: false,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 24.0,
                                        vertical: 16.0,
                                      ),
                                      child: _buildSignificanceContent(site),
                                    ),
                                  ),

                                  // FAQ Section
                                  if (site.commonQueries.isNotEmpty)
                                    CollapsibleSection(
                                      title: _getLocalizedString('faq'),
                                      icon: Icons.question_answer,
                                      color: HeritageTheme.primary,
                                      key:
                                          _sections
                                              .firstWhere((s) => s.id == 'faq')
                                              .key,
                                      initiallyExpanded: false,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 24.0,
                                          vertical: 16.0,
                                        ),
                                        child: _buildCommonQueriesContent(site),
                                      ),
                                    ),

                                  const SizedBox(height: 80), // Space for FAB
                                ],
                              ),
                            ),
                          ]),
                        ),
                      ],
                    ),
              ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed:
            () => launchMapsDirection(
              site.location.latitude,
              site.location.longitude,
              site.name,
            ),
        icon: const Icon(Icons.directions),
        label: Text(_getLocalizedString('navigate')),
        backgroundColor: siteTypeColor,
        tooltip: '${_getLocalizedString('directions')} ${site.name}',
      ),
    );
  }

  Widget _buildSiteHeader(HeritageSite site, BuildContext context) {
    final siteTypeColor = HeritageTheme.getSiteColor(site.type);
    final siteTypeIcon = HeritageTheme.getSiteIcon(site.type);

    return Stack(
      fit: StackFit.expand,
      children: [
        // Grey background as fallback
        Container(color: Colors.grey[300]),

        // Main site image - always fully visible
        Hero(
          tag: 'site_image_${site.id}',
          child: CachedImageWidget(
            siteId: site.id, // Using existing caching mechanism
            imageName: 'main.jpg',
            fit: BoxFit.cover,
          ),
        ),

        // Gradient overlay for better text visibility
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withOpacity(0.6),
                Colors.transparent,
                Colors.transparent,
                _showTitle ? Colors.white.withOpacity(0.9) : Colors.transparent,
              ],
              stops: const [0.0, 0.3, 0.7, 1.0],
            ),
          ),
        ),

        // Site name at bottom of image that fades in
        if (_showTitle)
          Positioned(
            bottom: 16,
            left: 24,
            right: 24,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: _showTitle ? 1.0 : 0.0,
              child: Text(
                site.name,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.white70,
                  shadows: [
                    Shadow(
                      offset: const Offset(0, 1),
                      blurRadius: 2.0,
                      color: Colors.white.withOpacity(0.5),
                    ),
                  ],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),

        // App bar with back button
        Positioned(
          top: MediaQuery.of(context).padding.top,
          left: 8,
          right: 8,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                // Wrap back button and site type in a Row
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.black38,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                      tooltip: _getLocalizedString('back'),
                    ),
                  ),

                  const SizedBox(width: 8),

                  // Site type badge
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: siteTypeColor.withOpacity(0.8),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(siteTypeIcon, color: Colors.white, size: 16),
                        const SizedBox(width: 8),
                        Text(
                          _getLocalizedString(site.type).toUpperCase(),
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // Action buttons grouped on right
              Row(
                children: [
                  // Share button
                  Container(
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: Colors.black38,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.share, color: Colors.white),
                      onPressed: () {
                        // This will need to be updated in your DeepLinkManager
                        DeepLinkManager().shareSite(site, context);
                      },
                      tooltip: _getLocalizedString('share'),
                    ),
                  ),

                  // QR Code button
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.black38,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.qr_code, color: Colors.white),
                      onPressed: () {
                        _showQRCodeDialog(site, context);
                      },
                      tooltip: _getLocalizedString('qr_code'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showQRCodeDialog(HeritageSite site, BuildContext context) {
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
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 16),
                  QRCodeGenerator().generateQRCode(site, size: 250),
                  SizedBox(height: 16),
                  Text(
                    _getLocalizedString('scan_to_view'),
                    style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 16),
                  // Fix the overflow by making the Row's children flexible
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Expanded(
                        // Add Expanded here
                        child: TextButton.icon(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Icon(Icons.close),
                          label: Text(_getLocalizedString('close')),
                        ),
                      ),
                      SizedBox(width: 8), // Add spacing between buttons
                      Expanded(
                        // Add Expanded here
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(context).pop();
                            QRCodeGenerator().shareQRCode(site, context);
                          },
                          icon: Icon(Icons.share),
                          label: Text(_getLocalizedString('share_qr_code')),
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
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: HeritageTheme.info.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: HeritageTheme.info.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: HeritageTheme.info, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _getLocalizedString('disclaimer'),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: HeritageTheme.info,
                      fontSize: 18,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _getLocalizedString('disclaimer_text'),
              style: TextStyle(
                color: HeritageTheme.info.withOpacity(0.8),
                height: 1.5,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationInfo(HeritageSite site) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.location_on, size: 20, color: HeritageTheme.error),
                const SizedBox(width: 8),
                Text(
                  _getLocalizedString('location_details'),
                  style: HeritageTheme.headingSmall,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.map, size: 16, color: HeritageTheme.textLight),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    site.location.address,
                    style: HeritageTheme.bodyMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.height,
                  size: 16,
                  color: HeritageTheme.textLight,
                ),
                const SizedBox(width: 8),
                Text(
                  '${_getLocalizedString('elevation')}: ${site.location.elevation}${_getLocalizedString('meters')}',
                  style: HeritageTheme.bodyMedium,
                ),
              ],
            ),
            if (site.location.directionalSignificance.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildDirectionalSignificance(site),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDirectionalSignificance(HeritageSite site) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _getLocalizedString('directional_significance'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        // List of directions instead of compass visualization
        ...site.location.directionalSignificance.entries.map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: HeritageTheme.info.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _getLocalizedString(entry.key).toUpperCase(),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: HeritageTheme.info,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(entry.value, style: const TextStyle(height: 1.3)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNearbyLandmarks(HeritageSite site) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.place, size: 20, color: HeritageTheme.success),
            const SizedBox(width: 8),
            Text(
              _getLocalizedString('nearby_landmarks'),
              style: HeritageTheme.headingSmall,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children:
              site.location.nearbyLandmarks
                  .map(
                    (landmark) => Chip(
                      label: Text(landmark),
                      backgroundColor: HeritageTheme.accent.withOpacity(0.1),
                      labelStyle: TextStyle(color: HeritageTheme.accent),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 0,
                      ),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  )
                  .toList(),
        ),
      ],
    );
  }

  Widget _buildArchitectureContent(HeritageSite site) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: HeritageTheme.info.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(Icons.architecture, color: HeritageTheme.info),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${_getLocalizedString('style')}: ${site.architecture.style}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: HeritageTheme.info,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ...site.architecture.mainStructures.map(
          (structure) => _buildStructureCard(structure),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: HeritageTheme.success.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(Icons.verified, color: HeritageTheme.success),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${_getLocalizedString('conservation_status')}: ${site.architecture.conservationStatus}',
                  style: TextStyle(
                    color: HeritageTheme.success,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStructureCard(Structure structure) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(structure.name, style: HeritageTheme.headingSmall),
            const SizedBox(height: 12),
            Text(
              structure.description,
              style: HeritageTheme.bodyMedium.copyWith(height: 1.5),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: HeritageTheme.info.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: HeritageTheme.info.withOpacity(0.2),
                  width: 1,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: HeritageTheme.info, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_getLocalizedString('significance')}: ${structure.significance}',
                      style: TextStyle(
                        fontStyle: FontStyle.italic,
                        color: HeritageTheme.info,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  structure.features.map((feature) {
                    // Use a custom container instead of Chip for better text wrapping
                    return Container(
                      margin: const EdgeInsets.only(bottom: 4, right: 4),
                      decoration: BoxDecoration(
                        color: HeritageTheme.info.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: HeritageTheme.info.withOpacity(0.2),
                          width: 1,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.check_circle,
                              size: 16,
                              color: HeritageTheme.info,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                feature,
                                style: TextStyle(
                                  color: HeritageTheme.info,
                                  fontSize: 14,
                                ),
                                overflow: TextOverflow.visible,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommonQueriesContent(HeritageSite site) {
    if (site.commonQueries.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...site.commonQueries
            .map(
              (query) => Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Theme(
                  data: Theme.of(
                    context,
                  ).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    title: Text(
                      query.question,
                      style: HeritageTheme.headingSmall,
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: _getCategoryColor(query.category)[50],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _getLocalizedString(query.category.toLowerCase()),
                              style: TextStyle(
                                fontSize: 14,
                                color: _getCategoryColor(query.category)[800],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    childrenPadding: const EdgeInsets.only(
                      left: 16,
                      right: 16,
                      bottom: 16,
                    ),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: _buildFormattedAnswer(query.answer),
                      ),
                    ],
                  ),
                ),
              ),
            )
            .toList(),
      ],
    );
  }

  // Helper method to format the answer with proper paragraphs
  Widget _buildFormattedAnswer(String answer) {
    // Split the text into paragraphs based on sentences
    List<String> paragraphs = [];

    // First try to split by double spaces or multiple periods which often indicate paragraph breaks
    if (answer.contains('  ') || answer.contains('..')) {
      paragraphs = answer.split(RegExp(r'(\s{2,}|\.\.)'));
    } else {
      // If there are no clear paragraph breaks, try to create them every 2-3 sentences
      List<String> sentences = answer.split(RegExp(r'(?<=[.!?])\s+'));

      for (int i = 0; i < sentences.length; i += 3) {
        int end = i + 3;
        if (end > sentences.length) end = sentences.length;
        paragraphs.add(sentences.sublist(i, end).join(' '));
      }
    }

    // Filter out empty paragraphs
    paragraphs = paragraphs.where((p) => p.trim().isNotEmpty).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children:
          paragraphs
              .map(
                (paragraph) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    paragraph.trim(),
                    style: HeritageTheme.bodyMedium.copyWith(height: 1.5),
                  ),
                ),
              )
              .toList(),
    );
  }

  // This section is shown for temples or churches
  Widget _buildDeityCard(Deity deity, Color siteTypeColor) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome, color: siteTypeColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(deity.name, style: HeritageTheme.headingMedium),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              deity.description,
              style: HeritageTheme.bodyMedium.copyWith(height: 1.5),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: siteTypeColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: siteTypeColor.withOpacity(0.2),
                  width: 1,
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: siteTypeColor, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_getLocalizedString('significance')}: ${deity.significance}',
                      style: TextStyle(
                        fontStyle: FontStyle.italic,
                        color: siteTypeColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _buildDeityForms(deity, siteTypeColor),
            const SizedBox(height: 16),
            _buildSpecialDays(deity, siteTypeColor),
          ],
        ),
      ),
    );
  }

  Widget _buildDeityForms(Deity deity, Color siteTypeColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.style, size: 16, color: siteTypeColor),
            const SizedBox(width: 8),
            Text(
              '${_getLocalizedString('forms')}:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children:
              deity.forms
                  .map(
                    (form) => Chip(
                      label: Text(form),
                      backgroundColor: siteTypeColor.withOpacity(0.1),
                      labelStyle: TextStyle(color: siteTypeColor),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 0,
                      ),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  )
                  .toList(),
        ),
      ],
    );
  }

  Widget _buildSpecialDays(Deity deity, Color siteTypeColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.event, size: 16, color: siteTypeColor),
            const SizedBox(width: 8),
            Text(
              '${_getLocalizedString('special_days')}:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...deity.specialDays.entries.map(
          (entry) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${entry.key}: ',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                Expanded(
                  child: Text(
                    entry.value,
                    style: TextStyle(color: Colors.grey[800]),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // This section is shown for churches and mosques
  Widget _buildSaintCard(Saint saint, String siteType) {
    final siteColor = HeritageTheme.getSiteColor(siteType);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.person, color: siteColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(saint.name, style: HeritageTheme.headingMedium),
                ),
              ],
            ),
            const SizedBox(height: 6),
            // Display the time period
            Text(
              saint.period,
              style: HeritageTheme.bodySmall.copyWith(
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              saint.description,
              style: HeritageTheme.bodyMedium.copyWith(height: 1.5),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: siteColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: siteColor.withOpacity(0.2), width: 1),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: siteColor, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_getLocalizedString('significance')}: ${saint.significance}',
                      style: TextStyle(
                        fontStyle: FontStyle.italic,
                        color: siteColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (saint.specialDays.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildSaintSpecialDays(saint, siteColor),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSaintSpecialDays(Saint saint, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.event, size: 16, color: color),
            const SizedBox(width: 8),
            Text(
              '${_getLocalizedString('special_days')}:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ...saint.specialDays.entries.map(
          (entry) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.05),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${entry.key}: ',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                Expanded(
                  child: Text(
                    entry.value,
                    style: TextStyle(color: Colors.grey[800]),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // This section is shown for forts and palaces
  Widget _buildHistoricalFigureCard(HistoricalFigure figure, String siteType) {
    final siteColor = HeritageTheme.getSiteColor(siteType);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.history_edu, color: siteColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(figure.name, style: HeritageTheme.headingMedium),
                      Text(
                        figure.title,
                        style: HeritageTheme.bodySmall.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            // Display the time period
            Container(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: siteColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                figure.period,
                style: HeritageTheme.bodySmall.copyWith(color: siteColor),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              figure.description,
              style: HeritageTheme.bodyMedium.copyWith(height: 1.5),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: siteColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: siteColor.withOpacity(0.2), width: 1),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: siteColor, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_getLocalizedString('significance')}: ${figure.significance}',
                      style: TextStyle(
                        fontStyle: FontStyle.italic,
                        color: siteColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRitualsContent(HeritageSite site) {
    // Get the available timing periods from the model
    final timingPeriods = site.visitingInfo.getAvailablePeriods();

    // If no periods, return empty widget
    if (timingPeriods.isEmpty) {
      return SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      site.isChurch ? Icons.church : Icons.schedule,
                      color: HeritageTheme.accent,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _getLocalizedString('site_timings'),
                      style: HeritageTheme.headingSmall,
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Display all relevant timing periods
                for (var period in timingPeriods) ...[
                  _buildTimingCard(period, site.visitingInfo.timings[period]),
                  const SizedBox(height: 12),
                ],

                // Handle daily_masses separately if not already covered
                if (site.visitingInfo.timings.containsKey('daily_masses') &&
                    !timingPeriods.contains('daily')) ...[
                  _buildDailyMassesCard(site),
                  const SizedBox(height: 12),
                ],

                // Handle festival_season separately
                if (site.visitingInfo.timings.containsKey(
                  'festival_season',
                )) ...[
                  _buildFestivalSeasonCard(site),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDailyMassesCard(HeritageSite site) {
    final masses = site.visitingInfo.timings['daily_masses'];
    if (masses == null || !(masses is List) || masses.isEmpty) {
      return SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: HeritageTheme.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: HeritageTheme.primary.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.church, color: HeritageTheme.primary, size: 20),
              const SizedBox(width: 8),
              Text(
                _getLocalizedString('daily_masses'),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: HeritageTheme.primary,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...List<String>.from(masses).map(
            (mass) => Padding(
              padding: const EdgeInsets.only(left: 16, bottom: 4),
              child: Row(
                children: [
                  Icon(
                    Icons.access_time,
                    size: 14,
                    color: HeritageTheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      mass,
                      style: TextStyle(color: HeritageTheme.primary),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSignificanceContent(HeritageSite site) {
    final significanceFields = site.allSignificanceFields;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // For each significance field, create a card
        ...significanceFields.entries.map((entry) {
          // Skip empty fields
          if (entry.value.isEmpty) return SizedBox.shrink();

          // Get properly capitalized label with "Significance" included
          final titleKey = entry.key;
          String title = _getLocalizedString(titleKey);
          if (title.isNotEmpty) {
            title = title[0].toUpperCase() + title.substring(1);

            // Add the word "Significance" if it's not already included in the translation
            final significanceWord = _getLocalizedString('significance');
            if (!title.toLowerCase().contains(significanceWord.toLowerCase())) {
              title = "$title $significanceWord";
            }
          }

          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            elevation: 3,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(_getSignificanceIcon(entry.key), color: _getSignificanceColor(entry.key)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          title,
                          style: HeritageTheme.headingSmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    entry.value,
                    style: HeritageTheme.bodyMedium.copyWith(height: 1.5),
                  ),
                ],
              ),
            ),
          );
        }).where((widget) => widget is! SizedBox).toList(), // Filter out empty widgets

        // Special features section
        if (site.significance.specialFeatures.isNotEmpty)
          _buildSpecialFeaturesContent(site),
      ],
    );
  }

  // Helper methods for the significance section
  IconData _getSignificanceIcon(String key) {
    switch (key.toLowerCase()) {
      case 'religious':
        return Icons.temple_buddhist;
      case 'architectural':
        return Icons.architecture;
      case 'cultural':
        return Icons.diversity_3;
      case 'historical':
        return Icons.history_edu;
      case 'archaeological':
        return Icons.landscape;
      case 'educational':
        return Icons.school;
      default:
        return Icons.info;
    }
  }

  Color _getSignificanceColor(String key) {
    switch (key.toLowerCase()) {
      case 'religious':
        return HeritageTheme.templeColor;
      case 'architectural':
        return HeritageTheme.info;
      case 'cultural':
        return HeritageTheme.secondary;
      case 'historical':
        return HeritageTheme.warning;
      case 'archaeological':
        return HeritageTheme.error;
      case 'educational':
        return HeritageTheme.primary;
      default:
        return HeritageTheme.accent;
    }
  }

  Widget _buildFestivalSeasonCard(HeritageSite site) {
    final festivalSeason = site.visitingInfo.timings['festival_season'];
    if (festivalSeason == null || !(festivalSeason is Map)) {
      return SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: HeritageTheme.error.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: HeritageTheme.error.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.celebration, color: HeritageTheme.error, size: 20),
              const SizedBox(width: 8),
              Text(
                _getLocalizedString('festival_season'),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: HeritageTheme.error,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Festival timing
          if (festivalSeason['timing'] != null) ...[
            Padding(
              padding: const EdgeInsets.only(left: 16, bottom: 4),
              child: Row(
                children: [
                  Icon(Icons.date_range, size: 14, color: HeritageTheme.error),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_getLocalizedString('timing')}: ${festivalSeason['timing']}',
                      style: TextStyle(color: HeritageTheme.error),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Festival services
          if (festivalSeason['services'] != null) ...[
            Padding(
              padding: const EdgeInsets.only(left: 16, bottom: 4),
              child: Row(
                children: [
                  Icon(Icons.event, size: 14, color: HeritageTheme.error),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_getLocalizedString('services')}: ${festivalSeason['services']}',
                      style: TextStyle(color: HeritageTheme.error),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Crowd advisory
          if (festivalSeason['crowd_advisory'] != null) ...[
            Padding(
              padding: const EdgeInsets.only(left: 16, bottom: 4),
              child: Row(
                children: [
                  Icon(Icons.groups, size: 14, color: HeritageTheme.error),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      festivalSeason['crowd_advisory'],
                      style: TextStyle(color: HeritageTheme.error),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTimingCard(String period, dynamic timingData) {
    // Set colors based on period
    final bgColor =
        period == 'morning'
            ? HeritageTheme.warning.withOpacity(0.1)
            : period == 'sunday'
            ? HeritageTheme.success.withOpacity(0.1)
            : HeritageTheme.accent.withOpacity(0.1);

    final textColor =
        period == 'morning'
            ? HeritageTheme.warning
            : period == 'sunday'
            ? HeritageTheme.success
            : HeritageTheme.accent;

    // Select appropriate icon
    final icon =
        period == 'morning'
            ? Icons.wb_sunny
            : period == 'evening'
            ? Icons.nightlight_round
            : period == 'sunday'
            ? Icons.calendar_today
            : period == 'weekdays'
            ? Icons.view_week
            : Icons.access_time;

    // Get opening and closing times
    final openTime = _currentSite!.visitingInfo.getOpeningTime(period);
    final closeTime = _currentSite!.visitingInfo.getClosingTime(period);

    // Get all services including masses for churches
    final allServices = _currentSite!.visitingInfo.getAllServices(period);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: textColor.withOpacity(0.3), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: textColor, size: 20),
              const SizedBox(width: 8),
              Text(
                '${_getLocalizedString(period.toLowerCase())}: $openTime - $closeTime',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: textColor,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          if (allServices.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              _currentSite!.isChurch
                  ? _getLocalizedString('services')
                  : _getLocalizedString('special_rituals'),
            ),
            const SizedBox(height: 4),
            ...allServices.map(
              (service) => Padding(
                padding: const EdgeInsets.only(left: 16, bottom: 4),
                child: Row(
                  children: [
                    // Use different icons based on service type
                    Icon(
                      service.toLowerCase().contains(
                            _getLocalizedString('mass').toLowerCase(),
                          )
                          ? Icons.church
                          : service.toLowerCase().contains(
                            _getLocalizedString('novena').toLowerCase(),
                          )
                          ? Icons.bookmark
                          : Icons.auto_awesome,
                      size: 14,
                      color: textColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(service, style: TextStyle(color: textColor)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAccessibility(HeritageSite site) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.accessible, color: HeritageTheme.info),
                const SizedBox(width: 8),
                Text(
                  _getLocalizedString('accessibility'),
                  style: HeritageTheme.headingSmall,
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...site.visitingInfo.accessibility.entries.map(
              (entry) => Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: HeritageTheme.info.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 2,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _getAccessibilityIcon(entry.key),
                            size: 16,
                            color: HeritageTheme.info,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _getLocalizedString(entry.key.toLowerCase()),
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: HeritageTheme.info,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...entry.value.map(
                      (info) => Padding(
                        padding: const EdgeInsets.only(left: 8, bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Icon(
                                Icons.check_circle,
                                size: 14,
                                color: HeritageTheme.info,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                info,
                                style: TextStyle(
                                  color: HeritageTheme.textMedium,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpecialFeaturesContent(HeritageSite site) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...site.significance.specialFeatures.map(
          (feature) => Card(
            margin: const EdgeInsets.only(bottom: 16),
            elevation: 3,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: HeritageTheme.warning.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.star,
                      color: HeritageTheme.warning,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(feature, style: HeritageTheme.headingSmall),
                        const SizedBox(height: 4),
                        Text(
                          _getLocalizedString('unique_characteristic'),
                          style: TextStyle(
                            color: HeritageTheme.textLight,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryContent(HeritageSite site) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: HeritageTheme.warning.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: HeritageTheme.warning.withOpacity(0.2),
              width: 1,
            ),
          ),
          child: Text(
            site.history.origin,
            style: TextStyle(
              fontSize: 16,
              height: 1.5,
              color: HeritageTheme.textDark,
            ),
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Icon(Icons.history_edu, color: HeritageTheme.primary),
            const SizedBox(width: 8),
            Text(
              _getLocalizedString('key_events'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: HeritageTheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...site.history.keyEvents.map(
          (event) => Card(
            margin: const EdgeInsets.only(bottom: 12),
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              title: Text(
                event.event,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('${event.date} - ${event.significance}'),
              ),
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: HeritageTheme.primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.history, color: HeritageTheme.primary),
              ),
              minLeadingWidth: 0,
            ),
          ),
        ),
        const SizedBox(height: 24),
        _buildMythology(site),
      ],
    );
  }

  Widget _buildMythology(HeritageSite site) {
    if (site.history.mythology.isEmpty) return SizedBox.shrink();

    // Use a more neutral title for non-temple sites
    final mythologyTitle = site.isTemple ? 'mythology' : 'legends_and_stories';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.auto_stories, color: HeritageTheme.secondary),
            const SizedBox(width: 8),
            Text(
              _getLocalizedString(mythologyTitle),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: HeritageTheme.secondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: HeritageTheme.secondary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children:
                site.history.mythology
                    .map(
                      (myth) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Icon(
                                Icons.auto_stories,
                                size: 18,
                                color: HeritageTheme.secondary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                myth,
                                style: TextStyle(
                                  color: HeritageTheme.textDark,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildVisitingInfoContent(HeritageSite site) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildDressCode(site),
        const SizedBox(height: 16),
        _buildGuidelines(site),
        const SizedBox(height: 16),
        _buildAccessibility(site),
      ],
    );
  }

  Widget _buildDressCode(HeritageSite site) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.checkroom, color: HeritageTheme.accent),
                const SizedBox(width: 8),
                Text(
                  _getLocalizedString('dress_code'),
                  style: HeritageTheme.headingSmall,
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...site.visitingInfo.dressCode.entries.map(
              (entry) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: HeritageTheme.accent.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _getLocalizedString(entry.key.toLowerCase()),
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: HeritageTheme.accent,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...entry.value.map(
                    (rule) => Padding(
                      padding: const EdgeInsets.only(left: 8, bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.check_circle,
                            size: 16,
                            color: HeritageTheme.accent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              rule,
                              style: const TextStyle(height: 1.3),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGuidelines(HeritageSite site) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.info, color: HeritageTheme.error),
                const SizedBox(width: 8),
                Text(
                  _getLocalizedString('guidelines'),
                  style: HeritageTheme.headingSmall,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: HeritageTheme.error.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: HeritageTheme.error.withOpacity(0.2),
                  width: 1,
                ),
              ),
              child: Column(
                children:
                    site.visitingInfo.guidelines
                        .map(
                          (guideline) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 3),
                                  child: Icon(
                                    Icons.warning_amber,
                                    size: 14,
                                    color: HeritageTheme.error,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    guideline,
                                    style: TextStyle(
                                      color: HeritageTheme.error.withOpacity(
                                        0.8,
                                      ),
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  MaterialColor _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'architecture':
        return Colors.blue;
      case 'religious':
        return Colors.purple;
      case 'history':
        return Colors.brown;
      case 'customs':
        return Colors.teal;
      case 'rituals':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  IconData _getAccessibilityIcon(String key) {
    switch (key) {
      case 'senior_citizens':
        return Icons.elderly;
      case 'disabled_access':
        return Icons.accessible;
      case 'medical_facilities':
        return Icons.medical_services;
      default:
        return Icons.info;
    }
  }
}
