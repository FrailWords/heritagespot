import 'package:flutter/material.dart';

import '../../theme/heritage_theme.dart';

class SiteTypeSelector extends StatelessWidget {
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

  @override
  Widget build(BuildContext context) {
    final double containerHeight = height ?? 46; // Match HomeTabScreen height
    final EdgeInsets containerMargin = margin ?? EdgeInsets.zero;
    final EdgeInsets containerPadding =
        padding ?? EdgeInsets.symmetric(horizontal: 16);

    return Container(
      height: containerHeight,
      margin: containerMargin,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: containerPadding,
        children: [
          _buildSiteTypeButton(
            'all',
            getLocalizedString('all_sites'),
            Icons.location_on_outlined,
            siteTypeCounts['all'] ?? 0,
            false,
          ),
          _buildSiteTypeButton(
            'temple',
            getLocalizedString('temples'),
            Icons.temple_hindu_outlined,
            siteTypeCounts['temple'] ?? 0,
            showCounts && siteTypeCounts['temple'] == 0,
          ),
          _buildSiteTypeButton(
            'mosque',
            getLocalizedString('mosques'),
            Icons.mosque_outlined,
            siteTypeCounts['mosque'] ?? 0,
            showCounts && siteTypeCounts['mosque'] == 0,
          ),
          _buildSiteTypeButton(
            'church',
            getLocalizedString('churches'),
            Icons.church_outlined,
            siteTypeCounts['church'] ?? 0,
            showCounts && siteTypeCounts['church'] == 0,
          ),
          _buildSiteTypeButton(
            'monument',
            getLocalizedString('monuments'),
            Icons.castle_outlined,
            siteTypeCounts['monument'] ?? 0,
            showCounts && siteTypeCounts['monument'] == 0,
          ),
        ],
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
    final isSelected = selectedSiteType == type;

    // Create the label text - show count only if showCounts is true
    final labelText = showCounts ? '$label ($count)' : label;

    // Button is disabled if globally disabled OR individually disabled
    final shouldDisable = isDisabled || disabled;

    return Container(
      margin: EdgeInsets.only(right: 8),
      child: ElevatedButton.icon(
        onPressed: shouldDisable ? null : () => onSiteTypeChanged(type),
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
