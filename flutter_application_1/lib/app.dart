import 'package:flutter/material.dart';

import 'features/announcements/university_announcements_repository.dart';
import 'features/home/university_academic_calendar_repository.dart';
import 'features/home/university_meal_menu_repository.dart';
import 'features/navigation/main_navigation_shell.dart';
import 'features/schedule/student_schedule_repository.dart';

class BaunMobilApp extends StatelessWidget {
  const BaunMobilApp({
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

  static const _navy = Color(0xFF173D64);
  static const _red = Color(0xFFC7474D);

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: _navy,
      primary: _navy,
      secondary: _red,
      surface: Colors.white,
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BAÜN Mobil',
      theme: ThemeData(
        colorScheme: scheme,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF4F6FA),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF4F6FA),
          foregroundColor: _navy,
          elevation: 0,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: Color(0xFFE8ECF2)),
          ),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: _navy.withValues(alpha: .1),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? _navy : const Color(0xFF737E8C),
            );
          }),
        ),
      ),
      home: MainNavigationShell(
        mealMenuRepository: mealMenuRepository,
        announcementsRepository: announcementsRepository,
        academicCalendarRepository: academicCalendarRepository,
        studentScheduleRepository: studentScheduleRepository,
      ),
    );
  }
}
