import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../marketplace/marketplace_screen.dart';
import 'campus_event.dart';
import 'lost_found_post.dart';
import 'campus_social_screen.dart';

class CampusLifeScreen extends StatelessWidget {
  const CampusLifeScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Kampüs yaşamı'),
        bottom: const TabBar(
          tabs: [
            Tab(icon: Icon(Icons.event_outlined), text: 'Etkinlikler'),
            Tab(icon: Icon(Icons.search_outlined), text: 'Kayıp / Buluntu'),
            Tab(icon: Icon(Icons.groups_outlined), text: 'Kampüs ağı'),
          ],
        ),
      ),
      body: const TabBarView(
        children: [
          CampusEventsScreen(),
          LostFoundScreen(),
          CampusSocialScreen(),
        ],
      ),
    ),
  );
}

class CampusEventsScreen extends StatelessWidget {
  const CampusEventsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isEmpty) {
      return const _CampusLifeState(
        icon: Icons.event_outlined,
        title: 'Etkinlikler hazırlanıyor',
        detail: 'Yaklaşan kampüs etkinlikleri burada paylaşılacak.',
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('campusEvents')
          .where('startsAt', isGreaterThanOrEqualTo: Timestamp.now())
          .orderBy('startsAt')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _CampusLifeState(
            icon: Icons.cloud_off_outlined,
            title: 'Etkinlikler yüklenemedi',
            detail: 'Bağlantını kontrol edip biraz sonra yeniden dene.',
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final events = snapshot.data!.docs
            .map(CampusEvent.fromDocument)
            .toList();
        if (events.isEmpty) {
          return const _CampusLifeState(
            icon: Icons.event_available_outlined,
            title: 'Yaklaşan etkinlik yok',
            detail: 'Yeni etkinlikler eklendiğinde burada görünür.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: events.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) =>
              _CampusEventCard(event: events[index]),
        );
      },
    );
  }
}

class _CampusEventCard extends StatelessWidget {
  const _CampusEventCard({required this.event});

  final CampusEvent event;

  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(event.title),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(formatCampusDateTime(event.startsAt)),
                const SizedBox(height: 6),
                Text(event.location),
                if (event.description.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text(event.description),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Kapat'),
            ),
          ],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const CircleAvatar(child: Icon(Icons.event_outlined)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 5),
                  Text(formatCampusDateTime(event.startsAt)),
                  Text(
                    event.location,
                    style: const TextStyle(color: Color(0xFF737E8C)),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    ),
  );
}

class LostFoundScreen extends StatefulWidget {
  const LostFoundScreen({super.key});

  @override
  State<LostFoundScreen> createState() => _LostFoundScreenState();
}

class _LostFoundScreenState extends State<LostFoundScreen> {
  String _kindFilter = 'all';
  bool _showMine = false;

  Future<void> _openCreatePost() async {
    if (Firebase.apps.isEmpty) return;
    var user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const MarketplaceAccountScreen(),
        ),
      );
      user = FirebaseAuth.instance.currentUser;
    }
    if (user == null || !mounted) return;

    await user.reload();
    user = FirebaseAuth.instance.currentUser;
    if (user == null || !mounted) return;
    if (!user.emailVerified) {
      _showMessage(
        'E-posta doğrulaması gerekli',
        'Kayıp-buluntu paylaşımı yapmak için önce hesap e-postanı doğrula.',
      );
      return;
    }

    final profile = await FirebaseFirestore.instance
        .collection('marketplaceUsers')
        .doc(user.uid)
        .get();
    if (!mounted) return;
    if (!profile.exists ||
        profile.data()?['verificationStatus'] != 'approved') {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Öğrenci doğrulaması gerekiyor'),
          content: const Text(
            'Kayıp-buluntu paylaşımı yapabilmek için proje ekibinin öğrenci hesabını onaylaması gerekir. Hesap durumunu Hesap ekranından takip edebilirsin.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Tamam'),
            ),
            FilledButton.tonal(
              onPressed: () {
                Navigator.pop(dialogContext);
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const MarketplaceAccountScreen(),
                  ),
                );
              },
              child: const Text('Hesap durumum'),
            ),
          ],
        ),
      );
      return;
    }

    if (profile.data()?['emailVerified'] != true) {
      await profile.reference.update({'emailVerified': true});
    }
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _LostFoundEditorScreen(user: user!),
      ),
    );
  }

  Future<void> _showMessage(String title, String detail) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(detail),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Tamam'),
        ),
      ],
    ),
  );

  Future<void> _reportPost(LostFoundPost post) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Paylaşımı bildirmek için giriş yap.')),
      );
      return;
    }
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Paylaşımı bildir'),
        children: [
          for (final value in const [
            'Yanıltıcı paylaşım',
            'Uygunsuz içerik',
            'Eşya teslim edildi veya eski',
            'Diğer',
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, value),
              child: Text(value),
            ),
        ],
      ),
    );
    if (reason == null || !mounted) return;
    try {
      await FirebaseFirestore.instance
          .collection('lostFoundReports')
          .doc('${post.id}_${user.uid}')
          .set({
            'postId': post.id,
            'reporterId': user.uid,
            'reason': reason,
            'status': 'open',
            'createdAt': FieldValue.serverTimestamp(),
          });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bildirimin admin ekibine iletildi.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bildirim gönderilemedi.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isEmpty) {
      return const _CampusLifeState(
        icon: Icons.search_outlined,
        title: 'Kayıp-buluntu hazırlanıyor',
        detail: 'Kampüsteki kayıp ve bulunan eşya paylaşımları burada olacak.',
      );
    }

    final user = FirebaseAuth.instance.currentUser;
    if (_showMine && user == null) {
      return _CampusLifeState(
        icon: Icons.account_circle_outlined,
        title: 'İlanlarımı görmek için giriş yap',
        detail: 'Kayıp-buluntu paylaşımlarını hesabınla yönetebilirsin.',
        action: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => const MarketplaceAccountScreen(),
          ),
        ),
      );
    }

    Query<Map<String, dynamic>> query = FirebaseFirestore.instance.collection(
      'lostFoundPosts',
    );
    query = _showMine
        ? query.where('ownerId', isEqualTo: user!.uid)
        : query.where('status', isEqualTo: 'active');

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: Column(
            children: [
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final entry in const [
                      ('all', 'Tümü'),
                      ('lost', 'Kayboldu'),
                      ('found', 'Bulundu'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(entry.$2),
                          selected: _kindFilter == entry.$1,
                          onSelected: (_) =>
                              setState(() => _kindFilter = entry.$1),
                        ),
                      ),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => setState(() => _showMine = !_showMine),
                  icon: Icon(
                    _showMine ? Icons.public_outlined : Icons.person_outline,
                  ),
                  label: Text(_showMine ? 'Tüm paylaşımlar' : 'Paylaşımlarım'),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: query.snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const _CampusLifeState(
                  icon: Icons.cloud_off_outlined,
                  title: 'Paylaşımlar yüklenemedi',
                  detail: 'Bağlantını kontrol edip biraz sonra yeniden dene.',
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final posts =
                  snapshot.data!.docs.map(LostFoundPost.fromDocument).where((
                    post,
                  ) {
                    final kindMatches =
                        _kindFilter == 'all' || post.kind == _kindFilter;
                    final notExpired =
                        post.expiresAt == null ||
                        post.expiresAt!.isAfter(DateTime.now());
                    return kindMatches && notExpired;
                  }).toList()..sort((left, right) {
                    final leftDate = left.createdAt ?? DateTime(2000);
                    final rightDate = right.createdAt ?? DateTime(2000);
                    return rightDate.compareTo(leftDate);
                  });
              if (posts.isEmpty) {
                return _CampusLifeState(
                  icon: Icons.search_off_outlined,
                  title: _showMine
                      ? 'Henüz paylaşımın yok'
                      : 'Bu filtrede paylaşım yok',
                  detail: _showMine
                      ? 'Kampüste kaybolan veya bulduğun bir eşyayı paylaşabilirsin.'
                      : 'Yeni paylaşımlar eklendiğinde burada görünür.',
                  action: _showMine ? _openCreatePost : null,
                  actionLabel: 'Paylaşım oluştur',
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                itemCount: posts.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final post = posts[index];
                  final isOwner = user?.uid == post.ownerId;
                  return _LostFoundCard(
                    post: post,
                    isOwner: isOwner,
                    onReport: () => _reportPost(post),
                    onStatus: (status) => FirebaseFirestore.instance
                        .collection('lostFoundPosts')
                        .doc(post.id)
                        .update({
                          'status': status,
                          'updatedAt': FieldValue.serverTimestamp(),
                        }),
                  );
                },
              );
            },
          ),
        ),
        if (!_showMine)
          SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _openCreatePost,
                icon: const Icon(Icons.add),
                label: const Text('Kayıp / bulunan eşya paylaş'),
              ),
            ),
          ),
      ],
    );
  }
}

class _LostFoundCard extends StatelessWidget {
  const _LostFoundCard({
    required this.post,
    required this.isOwner,
    required this.onReport,
    required this.onStatus,
  });

  final LostFoundPost post;
  final bool isOwner;
  final VoidCallback onReport;
  final ValueChanged<String> onStatus;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Chip(
                avatar: Icon(
                  post.kind == 'lost'
                      ? Icons.help_outline
                      : Icons.check_circle_outline,
                  size: 17,
                ),
                label: Text(post.kind == 'lost' ? 'Kayboldu' : 'Bulundu'),
                visualDensity: VisualDensity.compact,
              ),
              const Spacer(),
              if (post.status == 'resolved') const Chip(label: Text('Çözüldü')),
              PopupMenuButton<String>(
                tooltip: 'Paylaşım işlemleri',
                onSelected: (value) {
                  if (value == 'report') {
                    onReport();
                  } else {
                    onStatus(value);
                  }
                },
                itemBuilder: (_) => [
                  if (isOwner && post.status == 'active')
                    const PopupMenuItem(
                      value: 'resolved',
                      child: Text('Çözüldü olarak işaretle'),
                    ),
                  if (isOwner && post.status != 'active')
                    const PopupMenuItem(
                      value: 'active',
                      child: Text('Yeniden yayına al'),
                    ),
                  if (isOwner)
                    const PopupMenuItem(
                      value: 'removed',
                      child: Text('Paylaşımı kaldır'),
                    ),
                  if (!isOwner)
                    const PopupMenuItem(value: 'report', child: Text('Bildir')),
                ],
              ),
            ],
          ),
          Text(post.title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(post.description),
          const SizedBox(height: 9),
          Text(
            'Yer: ${post.location}',
            style: const TextStyle(color: Color(0xFF737E8C)),
          ),
          if (post.occurredAt != null)
            Text(
              '${post.kind == 'lost' ? 'Kaybolma' : 'Bulunma'} tarihi: ${formatCampusDateTime(post.occurredAt!).split('  ').first}',
              style: const TextStyle(color: Color(0xFF737E8C)),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Paylaşan: ${post.posterName}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              if (post.contactEmail?.isNotEmpty == true)
                TextButton.icon(
                  onPressed: () =>
                      launchUrl(Uri(scheme: 'mailto', path: post.contactEmail)),
                  icon: const Icon(Icons.mail_outline, size: 18),
                  label: const Text('E-posta'),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _LostFoundEditorScreen extends StatefulWidget {
  const _LostFoundEditorScreen({required this.user});

  final User user;

  @override
  State<_LostFoundEditorScreen> createState() => _LostFoundEditorScreenState();
}

class _LostFoundEditorScreenState extends State<_LostFoundEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _location = TextEditingController();
  final _name = TextEditingController();
  String _kind = 'lost';
  bool _showEmail = false;
  bool _saving = false;
  DateTime _occurredAt = DateUtils.dateOnly(DateTime.now());

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _location.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (date != null && mounted) setState(() => _occurredAt = date);
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    var saved = false;
    try {
      await FirebaseFirestore.instance.collection('lostFoundPosts').add({
        'kind': _kind,
        'title': _title.text.trim(),
        'description': _description.text.trim(),
        'location': _location.text.trim(),
        'occurredAt': Timestamp.fromDate(_occurredAt),
        'ownerId': widget.user.uid,
        'posterName': _name.text.trim(),
        'contactEmail': _showEmail ? widget.user.email : null,
        'status': 'active',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(const Duration(days: 30)),
        ),
      });
      saved = true;
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Paylaşım kaydedilemedi: $error')),
        );
      }
    } finally {
      // A successful pop starts removing this form route. Do not rebuild its
      // Form/TextFormField dependents while Navigator is deactivating them.
      if (mounted && !saved) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kayıp / bulunan eşya paylaş')),
    body: Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'lost',
                label: Text('Kayboldu'),
                icon: Icon(Icons.help_outline),
              ),
              ButtonSegment(
                value: 'found',
                label: Text('Bulundu'),
                icon: Icon(Icons.check_circle_outline),
              ),
            ],
            selected: {_kind},
            onSelectionChanged: (selected) =>
                setState(() => _kind = selected.first),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _title,
            hintLocales: const [Locale('tr', 'TR')],
            maxLength: 70,
            decoration: const InputDecoration(labelText: 'Eşya adı *'),
            validator: (value) => value == null || value.trim().length < 3
                ? 'Eşyanın adını yaz.'
                : null,
          ),
          TextFormField(
            controller: _description,
            hintLocales: const [Locale('tr', 'TR')],
            minLines: 3,
            maxLines: 6,
            maxLength: 500,
            decoration: const InputDecoration(labelText: 'Açıklama *'),
            validator: (value) => value == null || value.trim().length < 10
                ? 'En az 10 karakter açıklama yaz.'
                : null,
          ),
          TextFormField(
            controller: _location,
            hintLocales: const [Locale('tr', 'TR')],
            maxLength: 100,
            decoration: const InputDecoration(
              labelText: 'Kampüste kaybolduğu / bulunduğu yer *',
            ),
            validator: (value) => value == null || value.trim().length < 2
                ? 'Bir kampüs konumu yaz.'
                : null,
          ),
          OutlinedButton.icon(
            onPressed: _chooseDate,
            icon: const Icon(Icons.calendar_month_outlined),
            label: Text(
              '${_kind == 'lost' ? 'Kaybolma' : 'Bulunma'} tarihi: ${formatCampusDateTime(_occurredAt).split('  ').first}',
            ),
          ),
          TextFormField(
            controller: _name,
            hintLocales: const [Locale('tr', 'TR')],
            maxLength: 40,
            decoration: const InputDecoration(
              labelText: 'Adın veya görünen adın *',
            ),
            validator: (value) => value == null || value.trim().length < 2
                ? 'En az 2 karakter yaz.'
                : null,
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('E-posta adresimi paylaşımda göster'),
            subtitle: const Text('Kapalıysa e-posta adresin paylaşılmaz.'),
            value: _showEmail,
            onChanged: (value) => setState(() => _showEmail = value),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _saving ? null : _submit,
            icon: const Icon(Icons.publish_outlined),
            label: Text(_saving ? 'Paylaşılıyor…' : 'Paylaşımı yayımla'),
          ),
          const SizedBox(height: 8),
          const Text(
            'Paylaşımlar 30 gün sonra listeden düşer. Eşya teslim edilince paylaşımı çözüldü olarak işaretle.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Color(0xFF737E8C)),
          ),
        ],
      ),
    ),
  );
}

class _CampusLifeState extends StatelessWidget {
  const _CampusLifeState({
    required this.icon,
    required this.title,
    required this.detail,
    this.action,
    this.actionLabel = 'Tekrar dene',
  });

  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback? action;
  final String actionLabel;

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
          Text(detail, textAlign: TextAlign.center),
          if (action != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(onPressed: action, child: Text(actionLabel)),
          ],
        ],
      ),
    ),
  );
}
