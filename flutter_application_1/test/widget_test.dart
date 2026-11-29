import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/app.dart';
import 'package:flutter_application_1/features/announcements/announcement.dart';
import 'package:flutter_application_1/features/announcements/university_announcements_repository.dart';
import 'package:flutter_application_1/features/home/meal_menu.dart';
import 'package:flutter_application_1/features/home/academic_calendar.dart';
import 'package:flutter_application_1/features/home/university_academic_calendar_repository.dart';
import 'package:flutter_application_1/features/home/university_meal_menu_repository.dart';

void main() {
  testWidgets('home page displays the menu and latest-section labels', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      BaunMobilApp(
        mealMenuRepository: _FakeMenuRepository(),
        announcementsRepository: _FakeAnnouncementsRepository(),
        academicCalendarRepository: _FakeAcademicCalendarRepository(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('BAÜN Mobil'), findsOneWidget);
    expect(find.text('Bugünün menüsü'), findsOneWidget);
    expect(find.text('Mercimek Çorbası'), findsOneWidget);
    expect(find.text('Duyurular'), findsNWidgets(2));
    await tester.scrollUntilVisible(find.text('Akademik takvim'), 300);
    expect(find.text('Akademik takvim'), findsOneWidget);
  });

  testWidgets('navigation opens the live announcements list and other tabs', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      BaunMobilApp(
        mealMenuRepository: _FakeMenuRepository(),
        announcementsRepository: _FakeAnnouncementsRepository(),
        academicCalendarRepository: _FakeAcademicCalendarRepository(),
      ),
    );

    await tester.tap(find.byIcon(Icons.campaign_outlined));
    await tester.pumpAndSettle();
    expect(
      find.text('Balıkesir Üniversitesi resmî duyuruları'),
      findsOneWidget,
    );
    expect(find.text('Deneme duyurusu'), findsOneWidget);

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
    expect(find.text('Yerleşke seç'), findsOneWidget);
    expect(find.text('Çağış Yerleşkesi'), findsNWidgets(2));
  });
}

class _FakeMenuRepository implements MealMenuRepository {
  @override
  Future<MealMenu> fetchMenu() async {
    final today = DateTime.now();
    final date = DateTime(today.year, today.month, today.day);

    return MealMenu(
      weekStart: date,
      weekEnd: date,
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

class _FakeAnnouncementsRepository implements AnnouncementsRepository {
  @override
  Future<List<Announcement>> fetchAnnouncements() async => [
    Announcement(
      title: 'Deneme duyurusu',
      publishedAt: DateTime(2026, 11, 27),
      url: Uri.parse('https://balikesir.edu.tr/duyurular'),
    ),
  ];
}

class _FakeAcademicCalendarRepository implements AcademicCalendarRepository {
  @override
  Future<AcademicCalendar> fetchLatestCalendar() async => AcademicCalendar(
    academicYear: '2026-2027',
    url: Uri.parse('https://baunwebapi.balikesir.edu.tr/uploads/calendar.pdf'),
  );
}
