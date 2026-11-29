import 'dart:convert';

import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import 'academic_calendar.dart';

const universityAcademicCalendarUrl =
    'https://oidb.balikesir.edu.tr/akademik-takvim';

abstract interface class AcademicCalendarRepository {
  Future<AcademicCalendar> fetchLatestCalendar();
}

class UniversityAcademicCalendarRepository
    implements AcademicCalendarRepository {
  const UniversityAcademicCalendarRepository({this.client});

  final http.Client? client;

  @override
  Future<AcademicCalendar> fetchLatestCalendar() async {
    final activeClient = client ?? http.Client();
    try {
      final response = await activeClient
          .get(
            Uri.parse(universityAcademicCalendarUrl),
            headers: const {
              'Accept': 'text/html',
              'Accept-Language': 'tr-TR,tr;q=0.9',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        throw AcademicCalendarException(
          'Öğrenci İşleri sayfası yanıt vermedi (HTTP ${response.statusCode}).',
        );
      }

      final html = utf8.decode(response.bodyBytes, allowMalformed: true);
      final calendars = UniversityAcademicCalendarParser.parse(html);
      if (calendars.isEmpty) {
        throw const AcademicCalendarException(
          'Öğrenci İşleri sayfasında akademik takvim bulunamadı.',
        );
      }
      return calendars.first;
    } on AcademicCalendarException {
      rethrow;
    } catch (error) {
      throw AcademicCalendarException(
        'Akademik takvim alınamadı. İnternet bağlantını kontrol edip tekrar dene.',
        cause: error,
      );
    } finally {
      if (client == null) activeClient.close();
    }
  }
}

class AcademicCalendarException implements Exception {
  const AcademicCalendarException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => message;
}

class UniversityAcademicCalendarParser {
  static final _academicYearPattern = RegExp(
    r'(20\d{2})\s*[-–]\s*(20\d{2})\s+Eğitim\s*[-–]\s*Öğretim\s+Yılı\s+Akademik\s+Takvimi',
    caseSensitive: false,
  );

  static List<AcademicCalendar> parse(String source) {
    final document = html_parser.parse(source);
    final calendars = <AcademicCalendar>[];
    final seenUrls = <Uri>{};

    for (final link in document.querySelectorAll('.baun-icerik a[href]')) {
      final title = link.text.replaceAll(RegExp(r'\s+'), ' ').trim();
      final match = _academicYearPattern.firstMatch(title);
      final href = link.attributes['href'];
      if (match == null || href == null) continue;

      final uri = Uri.tryParse(href);
      if (uri == null) continue;
      final resolvedUri = Uri.parse(universityAcademicCalendarUrl)
          .resolveUri(uri);
      if (resolvedUri.scheme != 'https' ||
          resolvedUri.host != 'baunwebapi.balikesir.edu.tr' ||
          !resolvedUri.path.toLowerCase().endsWith('.pdf') ||
          !seenUrls.add(resolvedUri)) {
        continue;
      }

      calendars.add(
        AcademicCalendar(
          academicYear: '${match.group(1)}-${match.group(2)}',
          url: resolvedUri,
        ),
      );
    }

    calendars.sort((left, right) {
      final leftStartYear = int.parse(left.academicYear.substring(0, 4));
      final rightStartYear = int.parse(right.academicYear.substring(0, 4));
      return rightStartYear.compareTo(leftStartYear);
    });
    return calendars;
  }
}
