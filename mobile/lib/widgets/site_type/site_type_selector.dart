import 'package:flutter/material.dart';

import '../../theme/heritage_theme.dart';

enum SiteTypeSelectorStyle { chips, buttons }

class SiteTypeSelector extends StatelessWidget {
  final String selectedSiteType;
  final Function(String?) onSiteTypeChanged;
  final Map<String, int> siteTypeCounts;
  final String Function(String) getLocalizedString;
  final bool showCounts;
  final SiteTypeSelectorStyle style;
  final double? height;
  final EdgeInsets? margin;
  final EdgeInsets? padding;

  const SiteTypeSelector({
    Key? key,
    required this.selectedSiteType,
    required this.onSiteTypeChanged,
    required this.siteTypeCounts,
    required this.getLocalizedString,
    this.showCounts = true,
    this.style = SiteTypeSelectorStyle.chips,
    this.height,
    this.margin,
    this.padding,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final double containerHeight =
        height ?? (style == SiteTypeSelectorStyle.buttons ? 60 : 40);
    final EdgeInsets containerMargin =
        margin ??
        (style == SiteTypeSelectorStyle.buttons
            ? EdgeInsets.symmetric(vertical: 16)
            : EdgeInsets.zero);
    final EdgeInsets containerPadding =
        padding ??
        (style == SiteTypeSelectorStyle.buttons
            ? EdgeInsets.symmetric(horizontal: 16)
            : EdgeInsets.symmetric(horizontal: 8));

    return Container(
      height: containerHeight,
      margin: containerMargin,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: containerPadding,
        children: [
          _buildSiteTypeItem(
            'all',
            'all_sites',
            Icons.location_on_outlined,
            siteTypeCounts['all'] ?? 0,
            false,
          ),
          _buildSiteTypeItem(
            'temple',
            'temples',
            Icons.temple_hindu_outlined,
            siteTypeCounts['temple'] ?? 0,
            siteTypeCounts['temple'] == 0,
          ),
          _buildSiteTypeItem(
            'mosque',
            'mosques',
            Icons.mosque_outlined,
            siteTypeCounts['mosque'] ?? 0,
            siteTypeCounts['mosque'] == 0,
          ),
          _buildSiteTypeItem(
            'church',
            'churches',
            Icons.church_outlined,
            siteTypeCounts['church'] ?? 0,
            siteTypeCounts['church'] == 0,
          ),
          _buildSiteTypeItem(
            'monument',
            'monuments',
            Icons.account_balance_outlined,
            siteTypeCounts['monument'] ?? 0,
            siteTypeCounts['monument'] == 0,
          ),
        ],
      ),
    );
  }

  Widget _buildSiteTypeItem(
    String type,
    String labelKey,
    IconData icon,
    int count,
    bool disabled,
  ) {
    final isSelected = selectedSiteType == type;

    // Create the label text
    final labelText =
        showCounts
            ? '${getLocalizedString(labelKey)} ($count)'
            : _getDisplayLabel(labelKey);

    return Container(
      margin: EdgeInsets.only(right: 8),
      child: ElevatedButton.icon(
        onPressed: disabled ? null : () => onSiteTypeChanged(type),
        icon: Icon(icon, size: 16),
        label: Text(labelText, style: HeritageTheme.labelSmall),
        style: ElevatedButton.styleFrom(
          backgroundColor: isSelected ? HeritageTheme.tertiary : Colors.white,
          foregroundColor:
              isSelected ? HeritageTheme.neutral1 : HeritageTheme.neutral2,
          elevation: 0,
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color:
                  isSelected ? Colors.transparent : HeritageTheme.primaryDark,
              width: 1,
            ),
          ),
        ),
      ),
    );
  }

  // Helper method to get display labels for button style
  String _getDisplayLabel(String labelKey) {
    switch (labelKey) {
      case 'all_sites':
        return 'All Sites';
      case 'temples':
        return 'Temples';
      case 'mosques':
        return 'Mosques';
      case 'churches':
        return 'Churches';
      case 'monuments':
        return 'Monuments';
      default:
        return getLocalizedString(labelKey);
    }
  }
}
