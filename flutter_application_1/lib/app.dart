import 'package:flutter/material.dart';

import 'features/navigation/main_navigation_shell.dart';
import 'features/home/university_meal_menu_repository.dart';

class BaunMobilApp extends StatelessWidget {
  const BaunMobilApp({super.key, this.mealMenuRepository});

  final MealMenuRepository? mealMenuRepository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BAÜN Mobil',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: MainNavigationShell(mealMenuRepository: mealMenuRepository),
    );
  }
}
