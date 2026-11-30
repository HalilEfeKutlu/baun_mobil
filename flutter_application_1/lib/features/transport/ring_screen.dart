import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'ring_schedule.dart';

class RingScreen extends StatefulWidget {
  const RingScreen({super.key});

  @override
  State<RingScreen> createState() => _RingScreenState();
}

class _RingScreenState extends State<RingScreen> {
  Timer? _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isEmpty) {
      return const _RingMessage(
        icon: Icons.directions_bus_outlined,
        title: 'Ring saatleri hazırlanıyor',
        detail: 'Sefer bilgileri eklenince burada gösterilecek.',
      );
    }
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('ringRoutes').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _RingMessage(
            icon: Icons.cloud_off_outlined,
            title: 'Ring saatleri alınamadı',
            detail: 'Bağlantını kontrol edip biraz sonra yeniden dene.',
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final routes = snapshot.data!.docs
            .map(RingSchedule.fromDocument)
            .toList();
        final next = findNextRingDeparture(routes, _now);
        if (routes.isEmpty ||
            routes.every(
              (route) => route.times.isEmpty || route.weekdays.isEmpty,
            )) {
          return const _RingMessage(
            icon: Icons.directions_bus_outlined,
            title: 'Sefer saatleri henüz eklenmedi',
            detail: 'Saatler eklendiğinde en yakın ringin kalkışına kalan süre burada görünür.',
          );
        }
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
          children: [
            if (next != null) _NextDepartureCard(next: next, now: _now),
            if (next == null)
              const _RingMessage(
                icon: Icons.event_busy_outlined,
                title: 'Önümüzdeki hafta için sefer görünmüyor',
                detail: 'Saatler güncellenince bu alan otomatik yenilenir.',
              ),
            const SizedBox(height: 20),
            const Text(
              'Ring güzergâhları',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            for (final route in routes) _RouteCard(route: route),
          ],
        );
      },
    );
  }
}

class _NextDepartureCard extends StatelessWidget {
  const _NextDepartureCard({required this.next, required this.now});
  final NextRingDeparture next;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final seconds = next.dateTime.difference(now).inSeconds;
    final minutes = (seconds / 60).ceil();
    final remaining = minutes <= 1 ? '1 dakikadan az' : _duration(minutes);
    final sameDay =
        next.dateTime.year == now.year &&
        next.dateTime.month == now.month &&
        next.dateTime.day == now.day;
    final dayLabel = sameDay ? 'Bugün' : _weekday(next.dateTime.weekday);
    return Semantics(
      label:
          'En yakın ring $remaining sonra kalkıyor. Kalkış: ${next.schedule.origin}. Varış: ${next.schedule.destination}.',
      child: Card(
        color: const Color(0xFF173D64),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.near_me_outlined, color: Colors.white),
                  SizedBox(width: 8),
                  Text(
                    'Sana en yakın ring',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                remaining,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '$dayLabel · ${_time(next.dateTime)} · ${next.schedule.name}',
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 5),
              Text(
                '${next.schedule.origin} → ${next.schedule.destination}',
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RouteCard extends StatelessWidget {
  const _RouteCard({required this.route});
  final RingSchedule route;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(route.name, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 5),
          Text(
            '${route.origin} → ${route.destination}',
            style: const TextStyle(color: Color(0xFF737E8C)),
          ),
          const SizedBox(height: 9),
          Wrap(
            spacing: 7,
            runSpacing: 5,
            children: [
              for (final time in route.times)
                Chip(label: Text(time), visualDensity: VisualDensity.compact),
            ],
          ),
          Text(
            'Sefer günleri: ${route.weekdays.map(_weekday).join(', ')}',
            style: const TextStyle(fontSize: 12, color: Color(0xFF737E8C)),
          ),
          if (route.updatedAt != null) ...[
            const SizedBox(height: 5),
            Text(
              'Son güncelleme: ${_dateTime(route.updatedAt!)}',
              style: const TextStyle(fontSize: 11, color: Color(0xFF737E8C)),
            ),
          ],
        ],
      ),
    ),
  );
}

class _RingMessage extends StatelessWidget {
  const _RingMessage({
    required this.icon,
    required this.title,
    required this.detail,
  });
  final IconData icon;
  final String title;
  final String detail;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 46, color: const Color(0xFF547AA5)),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            detail,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF737E8C)),
          ),
        ],
      ),
    ),
  );
}

String _duration(int minutes) {
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return '$rest dakika';
  if (rest == 0) return '$hours saat';
  return '$hours saat $rest dakika';
}

String _time(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
String _dateTime(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year} ${_time(date)}';
String _weekday(int day) => const [
  'Pazartesi',
  'Salı',
  'Çarşamba',
  'Perşembe',
  'Cuma',
  'Cumartesi',
  'Pazar',
][day - 1];
