import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/home/university_academic_calendar_repository.dart';

void main() {
  test('selects the newest official academic-calendar PDF', () {
    const html = '''
      <div class="baun-icerik">
        <a href="https://baunwebapi.balikesir.edu.tr/uploads/old.pdf">
          2025-2026 Eğitim-Öğretim Yılı Akademik Takvimi
        </a>
        <a href="https://baunwebapi.balikesir.edu.tr/uploads/current.pdf">
          2026-2027 Eğitim-Öğretim Yılı Akademik Takvimi
        </a>
        <a href="https://example.com/fake.pdf">
          2027-2028 Eğitim-Öğretim Yılı Akademik Takvimi
        </a>
      </div>
    ''';

    final calendars = UniversityAcademicCalendarParser.parse(html);

    expect(calendars, hasLength(2));
    expect(calendars.first.academicYear, '2026-2027');
    expect(
      calendars.first.url,
      Uri.parse('https://baunwebapi.balikesir.edu.tr/uploads/current.pdf'),
    );
  });

  test('returns no calendars when the page has no recognized official PDF', () {
    expect(
      UniversityAcademicCalendarParser.parse(
        '<div class="baun-icerik"><a href="https://example.com/a.pdf">Takvim</a></div>',
      ),
      isEmpty,
    );
  });
}
