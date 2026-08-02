import 'package:flutter/material.dart';

import '../../theme/heritage_theme.dart';

class SiteTypeSelector extends StatefulWidget {
  final String selectedSiteType;
  final Function(String?) onSiteTypeChanged;
  final Map<String, int> siteTypeCounts;
  final String Function(String) getLocalizedString;
  final bool showCounts;
  final bool isDisabled;
  final double? height;
  final EdgeInsets? margin;
  final EdgeInsets? padding;

  const SiteTypeSelector({
    Key? key,
    required this.selectedSiteType,
    required this.onSiteTypeChanged,
    required this.siteTypeCounts,
    required this.getLocalizedString,
    this.showCounts = false,
    this.isDisabled = false,
    this.height,
    this.margin,
    this.padding,
  }) : super(key: key);

  // type_group id -> label key. Order is the chip bar's display order.
  // Icons come from HeritageTheme.getSiteIcon, which also knows these ids.
  static const _groups = [
    ('temples_sacred_sites', 'temples'),
    ('gurdwaras', 'gurdwaras'),
    ('mosques', 'mosques'),
    ('churches', 'churches'),
    ('monasteries', 'monasteries'),
    ('forts_palaces', 'forts_palaces'),
    ('monuments_heritage', 'monuments'),
  ];

  @override
  State<SiteTypeSelector> createState() => _SiteTypeSelectorState();
}

class _SiteTypeSelectorState extends State<SiteTypeSelector> {
  final ScrollController _scrollController = ScrollController();
  final Map<String, GlobalKey> _chipKeys = {
    'all': GlobalKey(),
    for (final (id, _) in SiteTypeSelector._groups) id: GlobalKey(),
  };

  bool _canScrollLeft = false;
  bool _canScrollRight = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_updateFadeEdges);
    // First layout is needed before maxScrollExtent/chip positions are known.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateFadeEdges();
      if (widget.selectedSiteType != 'all') _scrollToSelected();
    });
  }

  @override
  void didUpdateWidget(covariant SiteTypeSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedSiteType != widget.selectedSiteType) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToSelected());
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _updateFadeEdges() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    final canScrollLeft = position.pixels > position.minScrollExtent;
    final canScrollRight = position.pixels < position.maxScrollExtent;
    if (canScrollLeft != _canScrollLeft || canScrollRight != _canScrollRight) {
      setState(() {
        _canScrollLeft = canScrollLeft;
        _canScrollRight = canScrollRight;
      });
    }
  }

  void _scrollToSelected() {
    final context = _chipKeys[widget.selectedSiteType]?.currentContext;
    if (context != null) {
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        alignment: 0.5,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final double containerHeight = widget.height ?? 46;
    final EdgeInsets containerMargin = widget.margin ?? EdgeInsets.zero;
    final EdgeInsets containerPadding =
        widget.padding ?? EdgeInsets.symmetric(horizontal: 16);

    return Container(
      height: containerHeight,
      margin: containerMargin,
      child: ShaderMask(
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            _canScrollLeft ? Colors.transparent : Colors.black,
            Colors.black,
            Colors.black,
            _canScrollRight ? Colors.transparent : Colors.black,
          ],
          stops: const [0.0, 0.06, 0.94, 1.0],
        ).createShader(bounds),
        blendMode: BlendMode.dstIn,
        child: ListView(
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          padding: containerPadding,
          children: [
            _buildSiteTypeButton(
              'all',
              widget.getLocalizedString('all_sites'),
              Icons.location_on_outlined,
              widget.siteTypeCounts['all'] ?? 0,
              false,
            ),
            for (final (id, labelKey) in SiteTypeSelector._groups)
              _buildSiteTypeButton(
                id,
                widget.getLocalizedString(labelKey),
                HeritageTheme.getSiteIcon(id),
                widget.siteTypeCounts[id] ?? 0,
                widget.showCounts && widget.siteTypeCounts[id] == 0,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSiteTypeButton(
    String type,
    String label,
    IconData icon,
    int count,
    bool disabled,
  ) {
    final isSelected = widget.selectedSiteType == type;

    // Create the label text - show count only if showCounts is true
    final labelText = widget.showCounts ? '$label ($count)' : label;

    // Button is disabled if globally disabled OR individually disabled
    final shouldDisable = widget.isDisabled || disabled;

    return Container(
      key: _chipKeys[type],
      margin: EdgeInsets.only(right: 8),
      child: ElevatedButton.icon(
        onPressed:
            shouldDisable ? null : () => widget.onSiteTypeChanged(type),
        icon: Icon(
          icon,
          size: 16,
          color:
              shouldDisable
                  ? HeritageTheme.neutral2.withOpacity(0.4)
                  : HeritageTheme.primaryDark,
        ),
        label: Text(
          labelText,
          style: HeritageTheme.labelSmall.copyWith(
            fontWeight: FontWeight.bold,
            color:
                shouldDisable ? HeritageTheme.neutral2.withOpacity(0.4) : null,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor:
              shouldDisable
                  ? Colors.grey.withOpacity(0.1)
                  : (isSelected ? HeritageTheme.tertiary : Colors.white),
          foregroundColor:
              shouldDisable
                  ? HeritageTheme.neutral2.withOpacity(0.4)
                  : (isSelected
                      ? HeritageTheme.neutral1
                      : HeritageTheme.neutral2),
          elevation: 0,
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color:
                  shouldDisable
                      ? HeritageTheme.neutral2.withOpacity(0.2)
                      : (isSelected
                          ? Colors.transparent
                          : HeritageTheme.neutral1),
              width: 1,
            ),
          ),
        ),
      ),
    );
  }
}
