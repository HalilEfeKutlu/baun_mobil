import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/announcements/university_announcements_repository.dart';

void main() {
  test('parses the university announcements page card structure', () {
    const html = '''
      <a class="northwood-events__event-link"
         href="https://ulaum.balikesir.edu.tr/duyurular/staj-bilgilendirme">
        <div class="northwood-events__event-left">
          <div class="northwood-events__event-month">KAS</div>
          <div class="northwood-events__event-monthday">27</div>
          <div class="northwood-events__event-year">2026</div>
        </div>
        <div class="northwood-events__event-right">
          <div class="northwood-events__event-title">Öğrenci ​Stajı Hakkında</div>
        </div>
      </a>
      <a class="northwood-events__event-link" href="https://example.com/fake">
        <div class="northwood-events__event-month">KAS</div>
        <div class="northwood-events__event-monthday">26</div>
        <div class="northwood-events__event-year">2026</div>
        <div class="northwood-events__event-title">Üniversite dışı link</div>
      </a>
    ''';

    final result = UniversityAnnouncementsParser.parse(html);

    expect(result, hasLength(1));
    expect(result.single.title, 'Öğrenci Stajı Hakkında');
    expect(result.single.publishedAt, DateTime(2026, 11, 27));
    expect(
      result.single.url,
      Uri.parse('https://ulaum.balikesir.edu.tr/duyurular/staj-bilgilendirme'),
    );
  });

  test('returns an empty list when the source has no announcement cards', () {
    expect(
      UniversityAnnouncementsParser.parse('<main>Boş sayfa</main>'),
      isEmpty,
    );
  });
}
