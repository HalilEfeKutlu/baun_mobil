import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_cached_pdfview/flutter_cached_pdfview.dart';
import 'package:url_launcher/url_launcher.dart';

import 'academic_calendar.dart';
import 'meal_menu.dart';
import 'university_academic_calendar_repository.dart';
import 'university_meal_menu_repository.dart';
import '../transport/ring_schedule.dart';
import '../schedule/student_class.dart';
import '../schedule/student_schedule_repository.dart';
import '../schedule/student_schedule_screen.dart';
import '../campus_life/campus_life_screen.dart';
import '../campus_life/campus_event.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.repository,
    this.academicCalendarRepository,
    this.onOpenAnnouncements,
    this.onOpenRing,
    this.studentScheduleRepository,
    this.onOpenAssistant,
    super.key,
  });

  final MealMenuRepository repository;
  final AcademicCalendarRepository? academicCalendarRepository;
  final VoidCallback? onOpenAnnouncements;
  final VoidCallback? onOpenRing;
  final StudentScheduleRepository? studentScheduleRepository;
  final VoidCallback? onOpenAssistant;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<MealMenu> _menuFuture;
  late AcademicCalendarRepository _academicCalendarRepository;
  late Future<AcademicCalendar> _calendarFuture;
  late StudentScheduleRepository _studentScheduleRepository;
  late Future<List<StudentClass>> _scheduleFuture;

  @override
  void initState() {
    super.initState();
    _academicCalendarRepository =
        widget.academicCalendarRepository ??
        const UniversityAcademicCalendarRepository();
    _menuFuture = widget.repository.fetchMenu();
    _calendarFuture = _academicCalendarRepository.fetchLatestCalendar();
    _studentScheduleRepository =
        widget.studentScheduleRepository ?? LocalStudentScheduleRepository();
    _scheduleFuture = _studentScheduleRepository.loadClasses();
  }

  Future<void> _reload() async {
    setState(() {
      _menuFuture = widget.repository.fetchMenu();
      _calendarFuture = _academicCalendarRepository.fetchLatestCalendar();
      _scheduleFuture = _studentScheduleRepository.loadClasses();
    });
    try {
      await Future.wait<Object>([
        _menuFuture,
        _calendarFuture,
        _scheduleFuture,
      ]);
    } catch (_) {
      // The cards show their own error and retry states.
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          _WelcomeHeader(date: now),
          const SizedBox(height: 14),
          _AssistantShortcut(onTap: widget.onOpenAssistant),
          const SizedBox(height: 22),
          _SectionHeading(
            icon: Icons.restaurant_rounded,
            title: 'Bugünün menüsü',
            detail: 'Yemekhane',
          ),
          const SizedBox(height: 10),
          _buildMenuCard(context),
          const SizedBox(height: 22),
          _buildTodayScheduleCard(context, now),
          const SizedBox(height: 22),
          _RingOverviewCard(onTap: widget.onOpenRing),
          const SizedBox(height: 22),
          _SectionHeading(
            icon: Icons.campaign_rounded,
            title: 'Duyurular',
            detail: 'Üniversiteden',
          ),
          const SizedBox(height: 10),
          _AnnouncementsShortcut(onTap: widget.onOpenAnnouncements),
          const SizedBox(height: 22),
          const _CampusLifeShortcut(),
          const _NextCampusEventCard(),
          const SizedBox(height: 22),
          _SectionHeading(
            icon: Icons.event_note_rounded,
            title: 'Akademik takvim',
            detail: 'Önemli tarihler',
          ),
          const SizedBox(height: 10),
          _buildAcademicCalendarCard(),
        ],
      ),
    );
  }

  Widget _buildTodayScheduleCard(
    BuildContext context,
    DateTime now,
  ) => FutureBuilder<List<StudentClass>>(
    future: _scheduleFuture,
    builder: (context, snapshot) {
      final todayClasses =
          (snapshot.data ?? const <StudentClass>[])
              .where((item) => item.weekday == now.weekday)
              .toList()
            ..sort(compareStudentClasses);
      final upcoming = todayClasses
          .where((item) => item.endMinute > now.hour * 60 + now.minute)
          .toList();
          final currentMinute = now.hour * 60 + now.minute;
          StudentClass? currentClass;
          for (final item in todayClasses) {
            if (item.startMinute <= currentMinute &&
                item.endMinute > currentMinute) {
              currentClass = item;
              break;
            }
          }
          final nextClass = upcoming.isEmpty || currentClass != null
              ? null
              : upcoming.first;
      return Card(
        child: ListTile(
          onTap: () async {
            await Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => StudentScheduleScreen(
                  repository: _studentScheduleRepository,
                ),
              ),
            );
            if (mounted) {
              setState(() {
                _scheduleFuture = _studentScheduleRepository.loadClasses();
              });
            }
          },
          leading: const CircleAvatar(child: Icon(Icons.school_outlined)),
          title: const Text('Bugünkü ders programın'),
          subtitle: snapshot.connectionState == ConnectionState.waiting
              ? const Text('Program yükleniyor…')
                  : currentClass != null
                  ? Text('Şu an: ${currentClass.name}')
                  : nextClass == null
              ? Text(
                  todayClasses.isEmpty
                      ? 'Derslerini eklemek için dokun.'
                      : 'Bugünkü derslerin tamamlandı.',
                )
              : Text(
                  '${StudentClass.formatMinute(nextClass.startMinute)} · '
                  '${nextClass.name}'
                  '${nextClass.location.isEmpty ? '' : ' · ${nextClass.location}'}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
          trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
        ),
      );
    },
  );

  Widget _buildAcademicCalendarCard() {
    return FutureBuilder<AcademicCalendar>(
      future: _calendarFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingCard(label: 'Güncel takvim aranıyor…');
        }
        if (snapshot.hasError) {
          return _MessageCard(
            icon: Icons.event_busy_outlined,
            title: 'Akademik takvim alınamadı',
            detail: 'Bağlantını kontrol edip yeniden deneyebilirsin.',
            action: _reloadCalendar,
          );
        }

        final calendar = snapshot.data;
        if (calendar == null) {
          return const _MessageCard(
            icon: Icons.event_busy_outlined,
            title: 'Akademik takvim bulunamadı',
          );
        }
        return Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => _openCalendar(calendar),
            child: Padding(
              padding: const EdgeInsets.all(17),
              child: Row(
                children: [
                  const _IconTile(
                    icon: Icons.calendar_month_rounded,
                    color: Color(0xFF547AA5),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${calendar.academicYear} Eğitim-Öğretim Yılı',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Resmî akademik takvimi görüntüle',
                          style: TextStyle(color: Color(0xFF737E8C)),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _reloadCalendar() async {
    setState(() {
      _calendarFuture = _academicCalendarRepository.fetchLatestCalendar();
    });
    try {
      await _calendarFuture;
    } catch (_) {
      // The FutureBuilder presents the retry state.
    }
  }

  Future<void> _openCalendar(AcademicCalendar calendar) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text('${calendar.academicYear} Akademik Takvim'),
          ),
          body: PDF().cachedFromUrl(
            calendar.url.toString(),
            placeholder: (progress) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(value: progress / 100),
                  const SizedBox(height: 12),
                  Text('Takvim yükleniyor: %$progress'),
                ],
              ),
            ),
            errorWidget: (error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Akademik takvim açılamadı.'),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => launchUrl(calendar.url),
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('Tarayıcıda aç'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMenuCard(BuildContext context) {
    return FutureBuilder<MealMenu>(
      future: _menuFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingCard(label: 'Günün menüsü getiriliyor…');
        }
        if (snapshot.hasError) {
          return _MessageCard(
            icon: Icons.wifi_off_rounded,
            title: 'Menü alınamadı',
            detail: 'Biraz sonra yeniden deneyebilirsin.',
            action: _reload,
          );
        }

        final menu = snapshot.data;
        if (menu == null) {
          return const _MessageCard(
            icon: Icons.restaurant_menu_rounded,
            title: 'Üniversite sayfasında menü bulunamadı',
          );
        }
        final today = DateTime.now();
        if (!menu.includes(today)) {
          return _MessageCard(
            icon: Icons.restaurant_menu_rounded,
            title: 'Bugünün menüsü henüz yayımlanmamış',
            detail:
                'Sayfadaki liste ${_formatDate(menu.weekStart)} - ${_formatDate(menu.weekEnd)} tarihlerini kapsıyor.',
            footer: 'Kaynak: Balıkesir Üniversitesi',
          );
        }
        final todayMenu = menu.dayFor(today);
        if (todayMenu == null) {
          return const _MessageCard(
            icon: Icons.restaurant_menu_rounded,
            title: 'Bugün için yayımlanmış menü yok',
          );
        }

        return Card(
          clipBehavior: Clip.antiAlias,
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.white, Color(0xFFF9FBFE)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const _IconTile(
                      icon: Icons.restaurant_rounded,
                      color: Color(0xFF4C8A67),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${todayMenu.name} · ${_formatDate(today)}',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 15),
                  child: Divider(height: 1),
                ),
                for (var i = 0; i < todayMenu.meals.length; i++) ...[
                  if (i > 0) const SizedBox(height: 11),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Icon(
                          Icons.circle,
                          size: 7,
                          color: Color(0xFFC7474D),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(todayMenu.meals[i])),
                    ],
                  ),
                ],
                const SizedBox(height: 15),
                const Text(
                  'Kaynak: Balıkesir Üniversitesi',
                  style: TextStyle(fontSize: 12, color: Color(0xFF737E8C)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
}

class _CampusLifeShortcut extends StatelessWidget {
  const _CampusLifeShortcut();

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const CampusLifeScreen())),
      leading: const CircleAvatar(child: Icon(Icons.explore_outlined)),
      title: const Text('Kampüs yaşamı'),
      subtitle: const Text('Etkinlik, kayıp-buluntu ve öğrenci ağı'),
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
    ),
  );
}

class _AssistantShortcut extends StatelessWidget {
  const _AssistantShortcut({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      onTap: onTap,
      leading: const CircleAvatar(
        backgroundColor: Color(0xFFEAF1F8),
        child: Icon(Icons.auto_awesome_outlined, color: Color(0xFF173D64)),
      ),
      title: const Text('Üniversite asistanına sor'),
      subtitle: const Text('Yemek, duyuru ve kampüs bilgileri'),
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
    ),
  );
}

class _NextCampusEventCard extends StatelessWidget {
  const _NextCampusEventCard();

  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isEmpty) return const SizedBox.shrink();
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('campusEvents')
          .where('startsAt', isGreaterThanOrEqualTo: Timestamp.now())
          .orderBy('startsAt')
          .limit(1)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }
        final event = CampusEvent.fromDocument(snapshot.data!.docs.first);
        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Card(
            child: ListTile(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const CampusLifeScreen(),
                ),
              ),
              leading: const CircleAvatar(
                child: Icon(Icons.event_available_outlined),
              ),
              title: Text('Yaklaşan etkinlik: ${event.title}'),
              subtitle: Text(
                '${formatCampusDateTime(event.startsAt)} · ${event.location}',
              ),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
            ),
          ),
        );
      },
    );
  }
}

class _RingOverviewCard extends StatefulWidget {
  const _RingOverviewCard({this.onTap});
  final VoidCallback? onTap;
  @override
  State<_RingOverviewCard> createState() => _RingOverviewCardState();
}

class _RingOverviewCardState extends State<_RingOverviewCard> {
  late DateTime _now = DateTime.now();
  late final _ticker = Stream.periodic(const Duration(seconds: 20)).listen((_) {
    if (mounted) {
      setState(() => _now = DateTime.now());
    }
  });

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isEmpty) {
      return const SizedBox.shrink();
    }
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('ringRoutes').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const SizedBox.shrink();
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }
        final routes = snapshot.data!.docs
            .map(RingSchedule.fromDocument)
            .toList();
        final next = findNextRingDeparture(routes, _now);
        if (next == null) {
          return const SizedBox.shrink();
        }
        final seconds = next.dateTime.difference(_now).inSeconds;
        final minutes = (seconds / 60).ceil();
        final hours = minutes ~/ 60;
        final rest = minutes % 60;
        final remaining = hours == 0
            ? '$rest dk'
            : rest == 0
            ? '$hours sa'
            : '$hours sa $rest dk';
        final departureTime =
            '${next.dateTime.hour.toString().padLeft(2, '0')}:${next.dateTime.minute.toString().padLeft(2, '0')}';
        return Card(
          child: Semantics(
            button: widget.onTap != null,
            label:
                'En yakın ring $remaining sonra kalkıyor. '
                '${next.schedule.origin} konumundan '
                '${next.schedule.destination} yönüne. Kalkış saati $departureTime.',
            child: ListTile(
              onTap: widget.onTap,
              leading: const CircleAvatar(
                child: Icon(Icons.directions_bus_outlined),
              ),
              title: const Text('Sana en yakın ring'),
              subtitle: Text(
                '$remaining sonra · ${next.schedule.origin} → ${next.schedule.destination} · $departureTime',
              ),
              trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
            ),
          ),
        );
      },
    );
  }
}

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    const weekdays = [
      'Pazartesi',
      'Salı',
      'Çarşamba',
      'Perşembe',
      'Cuma',
      'Cumartesi',
      'Pazar',
    ];
    const months = [
      'Ocak',
      'Şubat',
      'Mart',
      'Nisan',
      'Mayıs',
      'Haziran',
      'Temmuz',
      'Ağustos',
      'Eylül',
      'Ekim',
      'Kasım',
      'Aralık',
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          colors: [Color(0xFF173D64), Color(0xFF28577F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${weekdays[date.weekday - 1]}, ${date.day} ${months[date.month - 1]}',
            style: const TextStyle(color: Color(0xFFD8E5F1), fontSize: 13),
          ),
          const SizedBox(height: 12),
          const Text(
            'Kampüs günün\nburada başlıyor.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 25,
              height: 1.18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Yemek, duyuru ve önemli tarihler tek yerde.',
            style: TextStyle(color: Color(0xFFD8E5F1), fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 19, color: const Color(0xFF173D64)),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
      Text(
        detail,
        style: const TextStyle(fontSize: 12, color: Color(0xFF737E8C)),
      ),
    ],
  );
}

class _AnnouncementsShortcut extends StatelessWidget {
  const _AnnouncementsShortcut({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          children: [
            _IconTile(icon: Icons.campaign_rounded, color: Color(0xFFC7474D)),
            SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Son duyuruları görüntüle',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Önemli gelişmeleri kaçırma',
                    style: TextStyle(color: Color(0xFF737E8C)),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, size: 16),
          ],
        ),
      ),
    ),
  );
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      color: color.withValues(alpha: .11),
      borderRadius: BorderRadius.circular(15),
    ),
    child: Icon(icon, color: color),
  );
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          const SizedBox.square(
            dimension: 21,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 13),
          Text(label),
        ],
      ),
    ),
  );
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
    required this.icon,
    required this.title,
    this.detail,
    this.footer,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? detail;
  final String? footer;
  final VoidCallback? action;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF547AA5)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (detail != null) ...[
                  const SizedBox(height: 5),
                  Text(
                    detail!,
                    style: const TextStyle(color: Color(0xFF737E8C)),
                  ),
                ],
                if (footer != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    footer!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF737E8C),
                    ),
                  ),
                ],
                if (action != null)
                  TextButton.icon(
                    onPressed: action,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Tekrar dene'),
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
