import 'dart:convert';

import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import 'announcement.dart';

const universityAnnouncementsUrl = 'https://balikesir.edu.tr/duyurular';

abstract interface class AnnouncementsRepository {
  Future<List<Announcement>> fetchAnnouncements();
}

class UniversityAnnouncementsRepository implements AnnouncementsRepository {
  const UniversityAnnouncementsRepository({this.client});

  final http.Client? client;

  @override
  Future<List<Announcement>> fetchAnnouncements() async {
    final activeClient = client ?? http.Client();
    try {
      final response = await activeClient
          .get(
            Uri.parse(universityAnnouncementsUrl),
            headers: const {
              'Accept': 'text/html',
              'Accept-Language': 'tr-TR,tr;q=0.9',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        throw AnnouncementsException(
          'Üniversite duyuru sayfası yanıt vermedi (HTTP ${response.statusCode}).',
        );
      }

      final html = utf8.decode(response.bodyBytes, allowMalformed: true);
      return UniversityAnnouncementsParser.parse(html);
    } on AnnouncementsException {
      rethrow;
    } catch (error) {
      throw AnnouncementsException(
        'Duyurular alınamadı. İnternet bağlantını kontrol edip tekrar dene.',
        cause: error,
      );
    } finally {
      if (client == null) activeClient.close();
    }
  }
}

class AnnouncementsException implements Exception {
  const AnnouncementsException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => message;
}

class UniversityAnnouncementsParser {
  static const _months = {
    'OCA': 1,
    'ŞUB': 2,
    'MAR': 3,
    'NİS': 4,
    'MAY': 5,
    'HAZ': 6,
    'TEM': 7,
    'AĞU': 8,
    'EYL': 9,
    'EKİ': 10,
    'KAS': 11,
    'ARA': 12,
  };

  static List<Announcement> parse(String source) {
    final document = html_parser.parse(source);
    final announcements = <Announcement>[];

    for (final link in document.querySelectorAll(
      'a.northwood-events__event-link',
    )) {
      final title = link
          .querySelector('.northwood-events__event-title')
          ?.text
          .replaceAll('\u200b', '')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      final href = link.attributes['href'];
      final date = _parseDate(link);
      if (title == null || title.isEmpty || href == null || date == null) {
        continue;
      }

      final uri = Uri.tryParse(href);
      if (uri == null) continue;
      final resolvedUri = Uri.parse(universityAnnouncementsUrl).resolveUri(uri);
      if (resolvedUri.scheme != 'https' ||
          !_isUniversityHost(resolvedUri.host)) {
        continue;
      }

      announcements.add(
        Announcement(title: title, publishedAt: date, url: resolvedUri),
      );
    }

    return announcements;
  }

  static DateTime? _parseDate(Element link) {
    final monthName = link
        .querySelector('.northwood-events__event-month')
        ?.text
        .trim()
        .toUpperCase();
    final dayText = link
        .querySelector('.northwood-events__event-monthday')
        ?.text
        .trim();
    final yearText = link
        .querySelector('.northwood-events__event-year')
        ?.text
        .trim();
    final month = monthName == null ? null : _months[monthName];
    final day = int.tryParse(dayText ?? '');
    final year = int.tryParse(yearText ?? '');
    if (month == null || day == null || year == null) return null;
    return DateTime.tryParse(
      '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}',
    );
  }

  static bool _isUniversityHost(String host) =>
      host == 'balikesir.edu.tr' || host.endsWith('.balikesir.edu.tr');
}
