import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/app.dart';
import 'package:flutter_application_1/features/home/meal_menu.dart';
import 'package:flutter_application_1/features/home/university_meal_menu_repository.dart';

void main() {
  testWidgets('home page displays the live menu result', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      BaunMobilApp(mealMenuRepository: _FakeMenuRepository()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ana Sayfa'), findsNWidgets(2));
    expect(find.text('🍽️ Yemek Menüsü'), findsOneWidget);
    expect(find.text('Mercimek Çorbası'), findsOneWidget);
    expect(find.text('📢 Son Duyurular'), findsOneWidget);
    expect(find.text('📅 Akademik Takvim'), findsOneWidget);
  });

  testWidgets('bottom navigation opens announcements, ring and map sections', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      BaunMobilApp(mealMenuRepository: _FakeMenuRepository()),
    );

    await tester.tap(find.byIcon(Icons.campaign_outlined));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Üniversite ve fakülte duyuruları resmî kaynaklara bağlandığında burada görünecek.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(Icons.directions_bus_outlined));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Ekip tarafından eklenen sefer saatleri ve duraklar burada listelenecek.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(Icons.map_outlined));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Yerleşke ve hizmet noktaları için harita altyapısı sonraki adımda eklenecek.',
      ),
      findsOneWidget,
    );
  });
}

class _FakeMenuRepository implements MealMenuRepository {
  @override
  Future<MealMenu> fetchMenu() async {
    final today = DateTime.now();
    final weekStart = DateTime(today.year, today.month, today.day);

    return MealMenu(
      weekStart: weekStart,
      weekEnd: weekStart,
      days: [
        MealMenuDay(
          weekday: today.weekday,
          name: 'Bugün',
          meals: const ['Mercimek Çorbası', 'Pirinç Pilavı'],
        ),
      ],
    );
  }
}
