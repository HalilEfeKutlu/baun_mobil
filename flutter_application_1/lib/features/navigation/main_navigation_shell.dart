import 'package:flutter/material.dart';

import '../announcements/announcements_screen.dart';
import '../home/home_screen.dart';
import '../home/university_meal_menu_repository.dart';
import '../map/campus_map_screen.dart';
import '../transport/ring_screen.dart';

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key, this.mealMenuRepository});

  final MealMenuRepository? mealMenuRepository;

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _selectedIndex = 0;

  static const _destinations = [
    _NavigationDestinationData(
      label: 'Ana Sayfa',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home,
    ),
    _NavigationDestinationData(
      label: 'Duyurular',
      icon: Icons.campaign_outlined,
      selectedIcon: Icons.campaign,
    ),
    _NavigationDestinationData(
      label: 'Ring',
      icon: Icons.directions_bus_outlined,
      selectedIcon: Icons.directions_bus,
    ),
    _NavigationDestinationData(
      label: 'Harita',
      icon: Icons.map_outlined,
      selectedIcon: Icons.map,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        repository:
            widget.mealMenuRepository ?? const UniversityMealMenuRepository(),
      ),
      const AnnouncementsScreen(),
      const RingScreen(),
      const CampusMapScreen(),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(_destinations[_selectedIndex].label)),
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: [
          for (final destination in _destinations)
            NavigationDestination(
              icon: Icon(destination.icon),
              selectedIcon: Icon(destination.selectedIcon),
              label: destination.label,
            ),
        ],
      ),
    );
  }
}

class _NavigationDestinationData {
  const _NavigationDestinationData({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
