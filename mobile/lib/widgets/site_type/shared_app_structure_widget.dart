import 'package:flutter/material.dart';

import '../../theme/heritage_theme.dart';
import '../heritage_burger_menu.dart';

class SharedAppStructure extends StatelessWidget {
  final Widget body;
  final int selectedIndex;
  final Function(int) onItemTapped;
  final Function(int) onNavigate;
  final String Function(String) getLocalizedString;

  const SharedAppStructure({
    Key? key,
    required this.body,
    required this.selectedIndex,
    required this.onItemTapped,
    required this.onNavigate,
    required this.getLocalizedString,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      drawer: HeritageBurgerMenu(onNavigate: onNavigate),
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
                  icon: Icon(Icons.menu, color: HeritageTheme.secondary),
                  onPressed: () => Scaffold.of(context).openEndDrawer(),
                ),
          ),
        ],
      ),
      endDrawer: HeritageBurgerMenu(onNavigate: onNavigate),
      body: SafeArea(
        bottom: false,
        child: Column(children: [Expanded(child: body)]),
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
            _buildNavItem(0, Icons.home_outlined, 'Home'),
            _buildNavItem(1, Icons.explore_outlined, 'Regions'),
            _buildNavItem(2, Icons.near_me_outlined, 'Near Me'),
            _buildNavItem(3, Icons.translate_outlined, 'Language'),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final bool isSelected = selectedIndex == index;
    return Expanded(
      child: InkWell(
        onTap: () => onItemTapped(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected ? HeritageTheme.secondary : HeritageTheme.info,
              size: 28,
            ),
            Text(
              label,
              style: HeritageTheme.labelSmall.copyWith(
                color:
                    isSelected ? HeritageTheme.secondary : HeritageTheme.info,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
