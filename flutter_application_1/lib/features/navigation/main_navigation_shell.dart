import 'package:flutter/material.dart';

import '../announcements/announcements_screen.dart';
import '../home/home_screen.dart';
import '../home/university_meal_menu_repository.dart';
import '../home/university_academic_calendar_repository.dart';
import '../announcements/university_announcements_repository.dart';
import '../map/campus_map_screen.dart';
import '../transport/ring_screen.dart';
import '../shared/baun_brand_mark.dart';
import '../marketplace/marketplace_screen.dart';
import '../schedule/student_schedule_repository.dart';
import '../assistant/university_assistant_screen.dart';
import '../assistant/university_assistant_service.dart';

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({
    super.key,
    this.mealMenuRepository,
    this.announcementsRepository,
    this.academicCalendarRepository,
    this.studentScheduleRepository,
  });

  final MealMenuRepository? mealMenuRepository;
  final AnnouncementsRepository? announcementsRepository;
  final AcademicCalendarRepository? academicCalendarRepository;
  final StudentScheduleRepository? studentScheduleRepository;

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
    _NavigationDestinationData(
      label: 'Pazar',
      icon: Icons.storefront_outlined,
      selectedIcon: Icons.storefront,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        repository:
            widget.mealMenuRepository ?? const UniversityMealMenuRepository(),
        academicCalendarRepository: widget.academicCalendarRepository,
        studentScheduleRepository: widget.studentScheduleRepository,
        onOpenAnnouncements: () => setState(() => _selectedIndex = 1),
        onOpenRing: () => setState(() => _selectedIndex = 2),
        onOpenAssistant: _openAssistant,
      ),
      AnnouncementsScreen(
        repository:
            widget.announcementsRepository ??
            const UniversityAnnouncementsRepository(),
      ),
      const RingScreen(),
      const CampusMapScreen(),
      const MarketplaceScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Row(
          children: [
            BaunBrandMark(size: 34),
            SizedBox(width: 10),
            Text(
              'BAÜN Mobil',
              style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -.3),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Üniversite asistanı',
            onPressed: _openAssistant,
            icon: const Icon(Icons.auto_awesome_outlined),
          ),
          IconButton(
            tooltip: 'Hesap',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const MarketplaceAccountScreen(),
              ),
            ),
            icon: const Icon(Icons.account_circle_outlined),
          ),
        ],
      ),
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

  void _openAssistant() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => UniversityAssistantScreen(
          service: UniversityAssistantService(
            mealMenuRepository:
                widget.mealMenuRepository ?? const UniversityMealMenuRepository(),
            announcementsRepository:
                widget.announcementsRepository ??
                const UniversityAnnouncementsRepository(),
            academicCalendarRepository: widget.academicCalendarRepository,
          ),
        ),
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
