import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/home/university_meal_menu_repository.dart';

void main() {
  test('parses the published week and weekday meals from university HTML', () {
    const html = '''
      <h2>16 KASIM - 20 KASIM Yemek Listesi</h2>
      <table>
        <tr>
          <td>Pazartesi</td>
          <td>KURU FASULYE (260 kcal)</td>
          <td>ŞEHRİYELİ PİRİNÇ PİLAVI(342 kcal)</td>
          <td>CACIK(117 kcal)</td>
        </tr>
        <tr>
          <td>Salı</td>
          <td>MERCİMEK ÇORBA(160 kcal)</td>
          <td>İZMİR KÖFTE(410 kcal)</td>
        </tr>
      </table>
    ''';

    final menu = MealMenuParser.parse(html, now: DateTime(2026, 11, 17));

    expect(menu.weekStart, DateTime(2026, 11, 16));
    expect(menu.weekEnd, DateTime(2026, 11, 20));
    expect(menu.days, hasLength(2));
    expect(menu.days.first.name, 'Pazartesi');
    expect(menu.days.first.meals, [
      'KURU FASULYE',
      'ŞEHRİYELİ PİRİNÇ PİLAVI',
      'CACIK',
    ]);
  });

  test('reports an error when the source format is not recognized', () {
    expect(
      () => MealMenuParser.parse('<html><body>Menü bulunamadı</body></html>'),
      throwsA(isA<MealMenuException>()),
    );
  });
}
