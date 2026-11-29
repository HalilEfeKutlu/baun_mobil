import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'announcement.dart';
import 'university_announcements_repository.dart';

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({required this.repository, super.key});

  final AnnouncementsRepository repository;

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  late Future<List<Announcement>> _announcementsFuture;

  @override
  void initState() {
    super.initState();
    _announcementsFuture = widget.repository.fetchAnnouncements();
  }

  Future<void> _reload() async {
    setState(() {
      _announcementsFuture = widget.repository.fetchAnnouncements();
    });
    try {
      await _announcementsFuture;
    } catch (_) {
      // FutureBuilder presents a retry message in the list.
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _reload,
      child: FutureBuilder<List<Announcement>>(
        future: _announcementsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const _ScrollableMessage(
              child: Center(child: CircularProgressIndicator()),
            );
          }

          if (snapshot.hasError) {
            return _ScrollableMessage(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.wifi_off, size: 40),
                      const SizedBox(height: 12),
                      Text(
                        snapshot.error.toString(),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: _reload,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Tekrar dene'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          final announcements = snapshot.data ?? const <Announcement>[];
          if (announcements.isEmpty) {
            return const _ScrollableMessage(
              child: Center(child: Text('Şu anda duyuru bulunamadı.')),
            );
          }

          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            itemCount: announcements.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              if (index == 0) {
                return const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Balıkesir Üniversitesi resmî duyuruları',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                );
              }

              final announcement = announcements[index - 1];
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    child: Text(announcement.publishedAt.day.toString()),
                  ),
                  title: Text(announcement.title),
                  subtitle: Text(_formatDate(announcement.publishedAt)),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () => _openAnnouncement(announcement),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _openAnnouncement(Announcement announcement) async {
    try {
      final opened = await launchUrl(
        announcement.url,
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) _showOpenError();
    } catch (_) {
      if (mounted) _showOpenError();
    }
  }

  void _showOpenError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Duyuru bağlantısı açılamadı.')),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
}

class _ScrollableMessage extends StatelessWidget {
  const _ScrollableMessage({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    children: [SizedBox(height: 280, child: child)],
  );
}
