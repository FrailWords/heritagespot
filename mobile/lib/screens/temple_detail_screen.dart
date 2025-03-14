import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/temple.dart';
import '../providers/language_provider.dart';
import '../services/deep_link_manager.dart';
import '../services/temple_data_service.dart';
import '../services/qr_code_generator.dart';
import '../utils/map_launcher.dart';
import '../utils/strings.dart';
import '../widgets/cached_image_widget.dart';
import '../widgets/zoomable_scroll_view.dart';

class TempleDetailScreen extends StatefulWidget {
  final Temple temple;
  final String? initialLanguageCode;

  const TempleDetailScreen({
    Key? key,
    required this.temple,
    this.initialLanguageCode,
  }) : super(key: key);

  @override
  State<TempleDetailScreen> createState() => _TempleDetailScreenState();
}

class _TempleDetailScreenState extends State<TempleDetailScreen> {
  final ScrollController _scrollController = ScrollController();
  final double _imageHeight = 250.0;
  bool _showTitle = false;
  bool _isLoading = false;
  Temple? _currentTemple;
  final _templeDataService = TempleDataService();

  // Safe provider handling
  LanguageProvider? _languageProvider;
  bool _isProviderInitialized = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _currentTemple = widget.temple;

    // If an initial language code was provided, load temple data in that language
    if (widget.initialLanguageCode != null) {
      _loadTempleInLanguage(widget.initialLanguageCode!);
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

  Future<void> _loadTempleInLanguage(String languageCode) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final temple = await _templeDataService.getTemple(
        widget.temple.id,
        languageCode: languageCode,
      );

      if (temple != null && mounted) {
        setState(() {
          _currentTemple = temple;
        });
      }
    } catch (e) {
      print('Error loading temple in language $languageCode: $e');
      // If there's an error, keep using the current temple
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
        _loadTempleInLanguage(currentLangCode);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Get current language code
    final languageCode = _languageProvider?.currentLanguage?.code ?? 'eng_Latn';

    // Get current temple data
    final temple = _currentTemple ?? widget.temple;

    return Scaffold(
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : ZoomableScrollView(
                scrollController: _scrollController,
                fixedHeaderHeight: _imageHeight,
                fixedHeader: _buildTempleHeader(
                  temple,
                  context,
                ), // Pass context here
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
                                  _buildOverviewSection(temple),
                                  _buildDisclaimerSection(),
                                  _buildArchitectureSection(temple),
                                  _buildDeitiesSection(temple),
                                  _buildRitualsSection(temple),
                                  _buildHistorySection(temple),
                                  _buildVisitingInfoSection(temple),
                                  _buildSpecialFeaturesSection(temple),
                                  _buildCommonQueriesSection(temple),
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
              temple.location.latitude,
              temple.location.longitude,
              temple.name,
            ),
        icon: const Icon(Icons.directions),
        label: Text(_getLocalizedString('navigate')),
        backgroundColor: Colors.green,
        tooltip: _getLocalizedString('directions') + ' ${temple.name}',
      ),
    );
  }

  Widget _buildTempleHeader(Temple temple, BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Grey background as fallback
        Container(color: Colors.grey[300]),

        // Main temple image - always fully visible
        Hero(
          tag: 'temple_image_${temple.id}',
          child: CachedImageWidget(
            templeId: temple.id,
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

        // Temple name at bottom of image that fades in
        if (_showTitle)
          Positioned(
            bottom: 16,
            left: 24,
            right: 24,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: _showTitle ? 1.0 : 0.0,
              child: Text(
                temple.name,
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
                        DeepLinkManager().shareTemple(temple, context);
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
                        _showQRCodeDialog(temple, context);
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

  // Add this function to your _TempleDetailScreenState class
  void _showQRCodeDialog(Temple temple, BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                temple.name,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 16),
              QRCodeGenerator().generateQRCode(temple, size: 250),
              SizedBox(height: 16),
              Text(
                _getLocalizedString('scan_to_view'),
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[700],
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  TextButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close),
                    label: Text(_getLocalizedString('close')),
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      QRCodeGenerator().shareQRCode(temple, context);
                    },
                    icon: Icon(Icons.share),
                    label: Text(_getLocalizedString('share_qr_code')),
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
          color: Colors.blue[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.blue[200]!, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: Colors.blue[700], size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _getLocalizedString('disclaimer'),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.blue[800],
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
                color: Colors.blue[800],
                height: 1.5,
                fontSize: 16, // Increased from default
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange[100],
                    // Darkening the background color
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.orange[300]!, width: 1.5),
                    // Adding a border
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        // Enhancing shadow for visibility
                        blurRadius: 5,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    _getLocalizedString(title),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange[800],
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8), // Space between header and divider
          Container(
            // Container for the divider
            width: double.infinity, // Ensures it stretches across the width
            child: Divider(
              color: Colors.orange[300], // Adjusted divider color
              thickness: 1.0, // Thickness of the divider
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewSection(Temple temple) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Text(
            temple.name,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 16),
        _buildSectionHeader('overview'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                temple.significance.religious,
                style: const TextStyle(fontSize: 16, height: 1.5),
              ),
              const SizedBox(height: 16),
              _buildLocationInfo(temple),
              const SizedBox(height: 16),
              _buildNearbyLandmarks(temple),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLocationInfo(Temple temple) {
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
                Icon(Icons.location_on, size: 20, color: Colors.red[700]),
                const SizedBox(width: 8),
                Text(
                  _getLocalizedString('location_details'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.map, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    temple.location.address,
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.height, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Text(
                  '${_getLocalizedString('elevation')}: ${temple.location.elevation}${_getLocalizedString('meters')}',
                  style: const TextStyle(fontSize: 15),
                ),
              ],
            ),
            if (temple.location.directionalSignificance.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildDirectionalSignificance(temple),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDirectionalSignificance(Temple temple) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _getLocalizedString('directional_significance'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        // List of directions instead of compass visualization
        ...temple.location.directionalSignificance.entries.map(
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
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    entry.key.toUpperCase(),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.blue[800],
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

  Widget _buildNearbyLandmarks(Temple temple) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.place, size: 20, color: Colors.green[700]),
            const SizedBox(width: 8),
            Text(
              _getLocalizedString('nearby_landmarks'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children:
              temple.location.nearbyLandmarks
                  .map(
                    (landmark) => Chip(
                      label: Text(landmark),
                      backgroundColor: Colors.orange[50],
                      labelStyle: TextStyle(color: Colors.orange[800]),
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

  Widget _buildArchitectureSection(Temple temple) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('architecture'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.architecture, color: Colors.blue[700]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${_getLocalizedString('style')}: ${temple.architecture.style}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.blue[800],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ...temple.architecture.mainStructures.map(
                (structure) => _buildStructureCard(structure),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.verified, color: Colors.green[700]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${_getLocalizedString('conservation_status')}: ${temple.architecture.conservationStatus}',
                        style: TextStyle(
                          color: Colors.green[800],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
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
            Text(
              structure.name,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              structure.description,
              style: const TextStyle(fontSize: 15, height: 1.5),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue[100]!, width: 1),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: Colors.blue[800], size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_getLocalizedString('significance')}: ${structure.significance}',
                      style: TextStyle(
                        fontStyle: FontStyle.italic,
                        color: Colors.blue[800],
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
                  structure.features
                      .map(
                        (feature) => Chip(
                          label: Text(feature),
                          backgroundColor: Colors.blue[50],
                          labelStyle: TextStyle(color: Colors.blue[800]),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 0,
                          ),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          avatar: Icon(
                            Icons.check_circle,
                            size: 16,
                            color: Colors.blue[800],
                          ),
                        ),
                      )
                      .toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeitiesSection(Temple temple) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('deities'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            children:
                temple.deities.map((deity) => _buildDeityCard(deity)).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildDeityCard(Deity deity) {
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
                Icon(Icons.auto_awesome, color: Colors.purple[700]),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    deity.name,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              deity.description,
              style: const TextStyle(fontSize: 15, height: 1.5),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.purple[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.purple[100]!, width: 1),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: Colors.purple[800], size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_getLocalizedString('significance')}: ${deity.significance}',
                      style: TextStyle(
                        fontStyle: FontStyle.italic,
                        color: Colors.purple[800],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _buildDeityForms(deity),
            const SizedBox(height: 16),
            _buildSpecialDays(deity),
          ],
        ),
      ),
    );
  }

  Widget _buildDeityForms(Deity deity) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.style, size: 16, color: Colors.purple[700]),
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
                      backgroundColor: Colors.purple[50],
                      labelStyle: TextStyle(color: Colors.purple[800]),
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

  Widget _buildSpecialDays(Deity deity) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.event, size: 16, color: Colors.purple[700]),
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

  Widget _buildRitualsSection(Temple temple) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('rituals'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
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
                          Icon(Icons.schedule, color: Colors.indigo[700]),
                          const SizedBox(width: 8),
                          Text(
                            _getLocalizedString('temple_timings'),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      for (var timing
                          in temple.visitingInfo.timings.entries) ...[
                        _buildTimingCard(timing.key, timing.value),
                        const SizedBox(height: 12),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTimingCard(String period, Timing timing) {
    final bgColor = period == 'morning' ? Colors.amber[50] : Colors.indigo[50];
    final textColor =
        period == 'morning' ? Colors.amber[800] : Colors.indigo[800];
    final icon = period == 'morning' ? Icons.wb_sunny : Icons.nightlight_round;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: period == 'morning' ? Colors.amber[200]! : Colors.indigo[200]!,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: textColor, size: 20),
              const SizedBox(width: 8),
              Text(
                '${_getLocalizedString(period.toLowerCase())}: ${timing.open} - ${timing.close}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: textColor,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          if (timing.specialRituals.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(_getLocalizedString('special_rituals')),
            const SizedBox(height: 4),
            ...timing.specialRituals.map(
              (ritual) => Padding(
                padding: const EdgeInsets.only(left: 16, bottom: 4),
                child: Row(
                  children: [
                    Icon(Icons.auto_awesome, size: 14, color: textColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(ritual, style: TextStyle(color: textColor)),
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

  Widget _buildHistorySection(Temple temple) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('history'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.amber[50],
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.amber[200]!, width: 1),
                ),
                child: Text(
                  temple.history.origin,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.5,
                    color: Colors.amber[900],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Icon(Icons.history_edu, color: Colors.brown[700], size: 20),
                  const SizedBox(width: 8),
                  Text(
                    _getLocalizedString('key_events'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.brown[800],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ...temple.history.keyEvents.map(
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
                        color: Colors.brown[50],
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.history, color: Colors.brown[700]),
                    ),
                    minLeadingWidth: 0,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              _buildMythology(temple),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMythology(Temple temple) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.auto_stories, color: Colors.deepPurple[700], size: 20),
            const SizedBox(width: 8),
            Text(
              _getLocalizedString('mythology'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.deepPurple[800],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.deepPurple[50],
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children:
                temple.history.mythology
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
                                color: Colors.deepPurple[700],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                myth,
                                style: TextStyle(
                                  color: Colors.deepPurple[900],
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

  Widget _buildVisitingInfoSection(Temple temple) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('visiting_info'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDressCode(temple),
              const SizedBox(height: 16),
              _buildGuidelines(temple),
              const SizedBox(height: 16),
              _buildAccessibility(temple),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDressCode(Temple temple) {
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
                Icon(Icons.checkroom, color: Colors.teal[700]),
                const SizedBox(width: 8),
                Text(
                  _getLocalizedString('dress_code'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...temple.visitingInfo.dressCode.entries.map(
              (entry) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.teal[50],
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _getLocalizedString(entry.key.toLowerCase()),
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.teal[800],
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
                            color: Colors.teal[700],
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

  Widget _buildGuidelines(Temple temple) {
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
                Icon(Icons.info, color: Colors.red[700]),
                const SizedBox(width: 8),
                Text(
                  _getLocalizedString('guidelines'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.red[100]!, width: 1),
              ),
              child: Column(
                children:
                    temple.visitingInfo.guidelines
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
                                    color: Colors.red[700],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    guideline,
                                    style: TextStyle(
                                      color: Colors.red[900],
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

  Widget _buildAccessibility(Temple temple) {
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
                Icon(Icons.accessible, color: Colors.blue[700]),
                const SizedBox(width: 8),
                Text(
                  _getLocalizedString('accessibility'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...temple.visitingInfo.accessibility.entries.map(
              (entry) => Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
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
                            color: Colors.blue[700],
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _getLocalizedString(entry.key.toLowerCase()),
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Colors.blue[800],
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
                                color: Colors.blue[700],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                info,
                                style: TextStyle(
                                  color: Colors.blue[900],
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

  Widget _buildSpecialFeaturesSection(Temple temple) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('special_features'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ...temple.significance.specialFeatures.map(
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
                            color: Colors.amber[100],
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.star,
                            color: Colors.amber[800],
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                feature,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _getLocalizedString('unique_characteristic'),
                                style: TextStyle(
                                  color: Colors.grey[600],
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
          ),
        ),
      ],
    );
  }

  Widget _buildCommonQueriesSection(Temple temple) {
    if (temple.commonQueries.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('faq'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            children:
                temple.commonQueries
                    .map(
                      (query) => Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Builder(
                          builder: (BuildContext context) {
                            return Theme(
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
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 18, // Increased from 16
                                  ),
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
                                          color:
                                              _getCategoryColor(
                                                query.category,
                                              )[50],
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Text(
                                          _getLocalizedString(
                                            query.category.toLowerCase(),
                                          ),
                                          style: TextStyle(
                                            fontSize: 14, // Increased from 12
                                            color:
                                                _getCategoryColor(
                                                  query.category,
                                                )[800],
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
                                expandedCrossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.grey[50],
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      query.answer,
                                      style: const TextStyle(
                                        height: 1.5,
                                        fontSize: 17, // Increased from default
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    )
                    .toList(),
          ),
        ),
      ],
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
}
