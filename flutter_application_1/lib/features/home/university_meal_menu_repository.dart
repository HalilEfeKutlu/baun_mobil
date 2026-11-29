import 'dart:convert';

import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import 'meal_menu.dart';

const universityMealMenuUrl = 'https://balikesir.edu.tr/yemek-listesi';

abstract interface class MealMenuRepository {
  Future<MealMenu> fetchMenu();
}

class UniversityMealMenuRepository implements MealMenuRepository {
  const UniversityMealMenuRepository({this.client});

  final http.Client? client;

  @override
  Future<MealMenu> fetchMenu() async {
    final activeClient = client ?? http.Client();
    try {
      final response = await activeClient
          .get(
            Uri.parse(universityMealMenuUrl),
            headers: const {
              'Accept': 'text/html',
              'Accept-Language': 'tr-TR,tr;q=0.9',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        throw MealMenuException(
          'Üniversite sayfası yanıt vermedi (HTTP ${response.statusCode}).',
        );
      }

      final html = utf8.decode(response.bodyBytes, allowMalformed: true);
      return MealMenuParser.parse(html);
    } on MealMenuException {
      rethrow;
    } catch (error) {
      throw MealMenuException(
        'Yemek menüsü alınamadı. İnternet bağlantını kontrol edip tekrar dene.',
        cause: error,
      );
    } finally {
      if (client == null) activeClient.close();
    }
  }
}

class MealMenuException implements Exception {
  const MealMenuException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => message;
}

class MealMenuParser {
  static const _months = {
    'OCAK': 1,
    'ŞUBAT': 2,
    'MART': 3,
    'NİSAN': 4,
    'MAYIS': 5,
    'HAZİRAN': 6,
    'TEMMUZ': 7,
    'AĞUSTOS': 8,
    'EYLÜL': 9,
    'EKİM': 10,
    'KASIM': 11,
    'ARALIK': 12,
  };

  static const _weekdays = {
    'pazartesi': (1, 'Pazartesi'),
    'salı': (2, 'Salı'),
    'çarşamba': (3, 'Çarşamba'),
    'perşembe': (4, 'Perşembe'),
    'cuma': (5, 'Cuma'),
  };

  static final _dateRangePattern = RegExp(
    r'(\d{1,2})\s+(OCAK|ŞUBAT|MART|NİSAN|MAYIS|HAZİRAN|TEMMUZ|AĞUSTOS|EYLÜL|EKİM|KASIM|ARALIK)'
    r'\s*[-–]\s*'
    r'(\d{1,2})\s+(OCAK|ŞUBAT|MART|NİSAN|MAYIS|HAZİRAN|TEMMUZ|AĞUSTOS|EYLÜL|EKİM|KASIM|ARALIK)'
    r'\s+YEMEK\s+L[Iİ]STES[Iİ]',
  );

  static MealMenu parse(String source, {DateTime? now}) {
    final document = html_parser.parse(source);
    final pageText = (document.body?.text ?? '').toUpperCase();
    final rangeMatch = _dateRangePattern.firstMatch(pageText);
    if (rangeMatch == null) {
      throw const MealMenuException(
        'Üniversite sayfasındaki menü tarih aralığı okunamadı.',
      );
    }

    final today = now ?? DateTime.now();
    final (weekStart, weekEnd) = _parseWeekRange(rangeMatch, today);
    final daysByWeekday = <int, MealMenuDay>{};

    for (final row in document.querySelectorAll('tr')) {
      final cells = row
          .querySelectorAll('th, td')
          .map((cell) => _normalize(cell.text))
          .where((cell) => cell.isNotEmpty)
          .toList();
      if (cells.isEmpty) continue;

      final rowParts = cells.length == 1
          ? cells.first.split(RegExp(r'\s*[|¦]\s*'))
          : cells;
      final weekday = _findWeekday(rowParts.first);
      if (weekday == null) continue;

      final meals = rowParts
          .skip(1)
          .map(_removeCalories)
          .where((meal) => meal.isNotEmpty)
          .toList();
      if (meals.isEmpty) continue;

      daysByWeekday[weekday.$1] = MealMenuDay(
        weekday: weekday.$1,
        name: weekday.$2,
        meals: meals,
      );
    }

    if (daysByWeekday.isEmpty) {
      throw const MealMenuException(
        'Üniversite sayfasındaki yemek tablosu okunamadı.',
      );
    }

    return MealMenu(
      weekStart: weekStart,
      weekEnd: weekEnd,
      days: daysByWeekday.values.toList()
        ..sort((first, second) => first.weekday.compareTo(second.weekday)),
    );
  }

  static (DateTime, DateTime) _parseWeekRange(RegExpMatch match, DateTime now) {
    final startDay = int.parse(match.group(1)!);
    final startMonth = _months[match.group(2)!.toUpperCase()]!;
    final endDay = int.parse(match.group(3)!);
    final endMonth = _months[match.group(4)!.toUpperCase()]!;

    var startYear = now.year;
    if (startMonth - now.month > 6) startYear--;
    if (now.month - startMonth > 6) startYear++;

    final weekStart = DateTime(startYear, startMonth, startDay);
    final endYear = endMonth < startMonth ? startYear + 1 : startYear;
    return (weekStart, DateTime(endYear, endMonth, endDay));
  }

  static (int, String)? _findWeekday(String value) {
    final normalized = _normalize(value).toLowerCase();
    for (final entry in _weekdays.entries) {
      if (normalized.startsWith(entry.key)) return entry.value;
    }
    return null;
  }

  static String _removeCalories(String value) {
    return _normalize(
      value.replaceAll(
        RegExp(r'\(?\s*\d+\s*kcal\s*\)?', caseSensitive: false),
        '',
      ),
    );
  }

  static String _normalize(String value) {
    return value.replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}
