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

// Simplified collapsible section widget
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
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
            decoration: BoxDecoration(
              color: HeritageTheme.tertiaryLight, // Light background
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
                Icon(
                  widget.icon,
                  color: HeritageTheme.secondary,
                ), // Secondary color for icons
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.title,
                    style: HeritageTheme.headingSmall.copyWith(
                      color:
                          HeritageTheme
                              .secondary, // Secondary color for section titles
                    ),
                  ),
                ),
                Icon(
                  _isExpanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  color: HeritageTheme.secondary, // Secondary color for arrows
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          child: _isExpanded ? widget.child : const SizedBox(height: 0),
        ),
      ],
    );
  }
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

    // Safe cleanup
    if (_isProviderInitialized && _languageProvider != null) {
      _languageProvider!.removeLanguageChangeListener(_onLanguageChanged);
    }

    super.dispose();
  }

  void _onScroll() {
    final scrollOffset = _scrollController.offset;
    final shouldShowTitle = scrollOffset > 50;

    if (shouldShowTitle != _showTitle) {
      setState(() => _showTitle = shouldShowTitle);
    }
  }

  String _getLocalizedString(String key) {
    final languageCode = _languageProvider?.currentLanguage?.code ?? 'eng_Latn';
    return AppStrings.get(key, languageCode);
  }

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
    final site = _currentSite ?? widget.site;

    return Scaffold(
      backgroundColor: Colors.white,
      body:
          _isLoading
              ? const Center(
                child: CircularProgressIndicator(color: HeritageTheme.primary),
              )
              : ZoomableScrollView(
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
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),

                                  // Overview Section - Always expanded
                                  OverviewSection(site: site),

                                  _buildDisclaimerSection(),

                                  // Architecture Section
                                  if (site
                                      .architecture
                                      .mainStructures
                                      .isNotEmpty)
                                    CollapsibleSection(
                                      title: _getLocalizedString(
                                        'architecture',
                                      ),
                                      icon: Icons.architecture,
                                      initiallyExpanded: false,
                                      child: ArchitectureSection(site: site),
                                    ),

                                  // Deities Section
                                  if (site.deities.isNotEmpty)
                                    CollapsibleSection(
                                      title: _getLocalizedString('deities'),
                                      icon: Icons.auto_awesome,
                                      initiallyExpanded: false,
                                      child: DeitiesSection(site: site),
                                    ),

                                  // Saints Section
                                  if (site.saints.isNotEmpty)
                                    CollapsibleSection(
                                      title: _getLocalizedString(
                                        site.isChurch
                                            ? 'saints'
                                            : 'religious_figures',
                                      ),
                                      icon: Icons.person,
                                      initiallyExpanded: false,
                                      child: DeitiesSection(
                                        site: site,
                                        showSaints: true,
                                      ),
                                    ),

                                  // Historical Figures Section
                                  if (site.historicalFigures.isNotEmpty)
                                    CollapsibleSection(
                                      title: _getLocalizedString(
                                        'historical_figures',
                                      ),
                                      icon: Icons.history_edu,
                                      initiallyExpanded: false,
                                      child: DeitiesSection(
                                        site: site,
                                        showHistoricalFigures: true,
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
                                    initiallyExpanded: false,
                                    child: RitualsSection(site: site),
                                  ),

                                  // History Section
                                  CollapsibleSection(
                                    title: _getLocalizedString('history'),
                                    icon: Icons.history,
                                    initiallyExpanded: false,
                                    child: HistorySection(site: site),
                                  ),

                                  // Visiting Info Section
                                  CollapsibleSection(
                                    title: _getLocalizedString('visiting_info'),
                                    icon: Icons.info,
                                    initiallyExpanded: false,
                                    child: VisitingInfoSection(site: site),
                                  ),

                                  // Significance Section
                                  CollapsibleSection(
                                    title: _getLocalizedString('significance'),
                                    icon: Icons.star_rate,
                                    initiallyExpanded: false,
                                    child: SignificanceSection(site: site),
                                  ),

                                  // FAQ Section
                                  if (site.commonQueries.isNotEmpty)
                                    CollapsibleSection(
                                      title: _getLocalizedString('faq'),
                                      icon: Icons.question_answer,
                                      initiallyExpanded: false,
                                      child: FAQSection(site: site),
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
      // Remove the floating action button since Navigate is now in header
      // floatingActionButton: FloatingActionButton.extended(...),
    );
  }

  Widget _buildSiteHeader(HeritageSite site) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Grey background as fallback
        Container(color: HeritageTheme.neutral2.withOpacity(0.2)),

        // Main site image
        Hero(
          tag: 'site_image_${site.id}',
          child: CachedImageWidget(
            siteId: site.id,
            imageName: 'main.jpg',
            fit: BoxFit.cover,
          ),
        ),

        // Gradient overlay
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

        // Site name that fades in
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
                style: HeritageTheme.headingMedium.copyWith(
                  color: Colors.white,
                  shadows: [
                    Shadow(
                      offset: const Offset(0, 1),
                      blurRadius: 2.0,
                      color: Colors.black.withOpacity(0.5),
                    ),
                  ],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),

        // App bar with correct button positioning
        Positioned(
          top: MediaQuery.of(context).padding.top + 8,
          left: 16,
          right: 16,
          child: Column(
            children: [
              // Top row: Back, Share, QR buttons on LEFT - Navigate on RIGHT
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Left side: Back, Share, QR buttons
                  Row(
                    children: [
                      // Back button
                      Container(
                        decoration: BoxDecoration(
                          color: HeritageTheme.primary, // Dark blue background
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: IconButton(
                          icon: const Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                          ),
                          onPressed: () => Navigator.pop(context),
                          tooltip: _getLocalizedString('back'),
                          iconSize: 20,
                        ),
                      ),

                      const SizedBox(width: 8),

                      // Share button
                      Container(
                        decoration: BoxDecoration(
                          color: HeritageTheme.primary, // Dark blue background
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.share, color: Colors.white),
                          onPressed:
                              () => DeepLinkManager().shareSite(site, context),
                          tooltip: _getLocalizedString('share'),
                          iconSize: 20,
                        ),
                      ),

                      const SizedBox(width: 8),

                      // QR Code button
                      Container(
                        decoration: BoxDecoration(
                          color: HeritageTheme.primary, // Dark blue background
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.qr_code, color: Colors.white),
                          onPressed: () => _showQRCodeDialog(site),
                          tooltip: _getLocalizedString('qr_code'),
                          iconSize: 20,
                        ),
                      ),
                    ],
                  ),

                  // Right side: Navigate button
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: HeritageTheme.success, // Green background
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
                            Icons.navigation,
                            color: Colors.white,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _getLocalizedString('navigate'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Bottom row: Site type badge positioned at bottom left
              Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  // Site type badge on bottom left - positioned independently
                  Container(
                    margin: const EdgeInsets.only(
                      left: 0,
                    ), // Align to very left
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: HeritageTheme.secondary, // Brown background
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          HeritageTheme.getSiteIcon(site.type),
                          color: Colors.white,
                          size: 14,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _getLocalizedString(site.type).toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                        ),
                      ],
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
                    _getLocalizedString('scan_to_view'),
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
                          icon: const Icon(Icons.close),
                          label: Text(_getLocalizedString('close')),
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
                          icon: const Icon(Icons.share),
                          label: Text(_getLocalizedString('share_qr_code')),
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
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: HeritageTheme.tertiaryLight, // Light background
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: HeritageTheme.tertiary.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  color: HeritageTheme.primary, // Primary color for icon
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _getLocalizedString('disclaimer'),
                    style: HeritageTheme.labelMedium.copyWith(
                      color: HeritageTheme.primary, // Primary color for header
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _getLocalizedString('disclaimer_text'),
              style: HeritageTheme.bodyMedium.copyWith(
                color: HeritageTheme.neutral2, // Neutral for body text
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
