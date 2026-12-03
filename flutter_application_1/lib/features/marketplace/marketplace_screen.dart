import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

const _categories = [
  'Tümü',
  'Kitap',
  'Kıyafet',
  'Elektronik',
  'Ev eşyası',
  'Diğer',
];

class MarketplaceScreen extends StatefulWidget {
  const MarketplaceScreen({super.key});

  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen> {
  String _category = 'Tümü';
  String _query = '';
  bool _sortByPrice = false;

  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isEmpty) {
      return const _MessageState(
        icon: Icons.storefront_outlined,
        title: 'İkinci el pazarı hazır değil',
        detail: 'Pazar hizmeti Firebase bağlantısı kullanıma açıldığında burada görünecek.',
      );
    }
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openSellerFlow,
        icon: const Icon(Icons.add),
        label: const Text('İlan ver'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              children: [
                TextField(
                  onChanged: (value) =>
                      setState(() => _query = value.trim().toLowerCase()),
                  decoration: InputDecoration(
                    hintText: 'Kitap, kıyafet veya eşya ara',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final category in _categories)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(category),
                            selected: category == _category,
                            onSelected: (_) =>
                                setState(() => _category = category),
                          ),
                        ),
                    ],
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () =>
                        setState(() => _sortByPrice = !_sortByPrice),
                    icon: const Icon(Icons.sort),
                    label: Text(
                      _sortByPrice
                          ? 'Fiyat: düşükten yükseğe'
                          : 'Sıralama: yeniler',
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('marketplaceListings')
                  .where('status', whereIn: const ['active', 'reserved'])
                  .limit(100)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _MessageState(
                    icon: Icons.cloud_off_outlined,
                    title: 'İlanlar şu an yüklenemiyor',
                    detail: 'Biraz sonra tekrar deneyebilirsin.',
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data!.docs.where((doc) {
                  final data = doc.data();
                  final categoryMatch =
                      _category == 'Tümü' || data['category'] == _category;
                  final search =
                      '${data['title'] ?? ''} ${data['description'] ?? ''}'
                          .toLowerCase();
                  final expiry = data['expiresAt'];
                  final notExpired =
                      expiry is! Timestamp ||
                      expiry.toDate().isAfter(DateTime.now());
                  return notExpired &&
                      categoryMatch &&
                      (_query.isEmpty || search.contains(_query));
                }).toList();
                docs.sort((a, b) {
                  if (_sortByPrice) {
                    final aPrice = (a.data()['price'] as num?) ?? 0;
                    final bPrice = (b.data()['price'] as num?) ?? 0;
                    return aPrice.compareTo(bPrice);
                  }
                  final aDate = a.data()['createdAt'];
                  final bDate = b.data()['createdAt'];
                  if (aDate is! Timestamp || bDate is! Timestamp) return 0;
                  return bDate.compareTo(aDate);
                });
                if (docs.isEmpty) {
                  return const _MessageState(
                    icon: Icons.storefront_outlined,
                    title: 'Henüz ilan yok',
                    detail: 'Aradığın ürün yoksa ilk ilanı sen verebilirsin.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 96),
                  itemCount: docs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) => _ListingCard(
                    id: docs[index].id,
                    data: docs[index].data(),
                    isOwner:
                        FirebaseAuth.instance.currentUser?.uid ==
                        docs[index].data()['sellerId'],
                    onReport: () => _reportListing(docs[index].id),
                    onStatus: (status) => docs[index].reference.update({
                      'status': status,
                      'updatedAt': FieldValue.serverTimestamp(),
                    }),
                    onEdit: () => _editListing(context, docs[index]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editListing(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (_) =>
          _ListingEditorDialog(reference: doc.reference, initial: doc.data()),
    );
  }

  Future<void> _reportListing(String listingId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('İlanı bildirmek için giriş yap.')),
      );
      return;
    }
    const reasons = [
      'Yanıltıcı ilan',
      'Uygunsuz içerik',
      'Satılmış veya eski ilan',
      'Diğer',
    ];
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('İlanı bildir'),
        children: [
          for (final option in reasons)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, option),
              child: Text(option),
            ),
        ],
      ),
    );
    if (reason == null || !mounted) return;
    try {
      await FirebaseFirestore.instance
          .collection('marketplaceReports')
          .doc('${listingId}_${user.uid}')
          .set({
            'listingId': listingId,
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

  Future<void> _openSellerFlow() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const MarketplaceAccountScreen(),
        ),
      );
      return;
    }
    await user.reload();
    final refreshed = FirebaseAuth.instance.currentUser;
    if (refreshed == null || !refreshed.emailVerified) {
      if (mounted) {
        await _showInfo(
          'E-posta doğrulaması gerekli',
          'Hesabındaki doğrulama bağlantısını açıp tekrar dene.',
        );
      }
      return;
    }
    final profile = await FirebaseFirestore.instance
        .collection('marketplaceUsers')
        .doc(user.uid)
        .get();
    if (!mounted) return;
    if (refreshed.emailVerified &&
        profile.exists &&
        profile.data()?['emailVerified'] != true) {
      await FirebaseFirestore.instance
          .collection('marketplaceUsers')
          .doc(user.uid)
          .update({'emailVerified': true});
      if (!mounted) return;
    }
    if (profile.data()?['verificationStatus'] != 'approved') {
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _VerificationRequestScreen(user: refreshed),
        ),
      );
      return;
    }
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _CreateListingScreen(user: refreshed),
      ),
    );
  }

  Future<void> _showInfo(String title, String detail) => showDialog<void>(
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
}

class _ListingCard extends StatelessWidget {
  const _ListingCard({
    required this.id,
    required this.data,
    required this.isOwner,
    required this.onReport,
    required this.onStatus,
    required this.onEdit,
  });
  final String id;
  final Map<String, dynamic> data;
  final bool isOwner;
  final VoidCallback onReport;
  final ValueChanged<String> onStatus;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final price = data['price'] as num?;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    data['title'] as String? ?? 'İsimsiz ilan',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                if (price != null)
                  Text(
                    '${price.toStringAsFixed(0)} ₺',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF173D64),
                    ),
                  ),
              ],
            ),
            if (data['status'] == 'reserved')
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Chip(label: Text('Ayrıldı')),
              ),
            const SizedBox(height: 7),
            Text(
              data['description'] as String? ?? '',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
            Text(
              '${data['condition'] ?? 'Belirtilmedi'} · Teslim: ${data['pickupLocation'] ?? 'Çağış Kampüsü'}',
              style: const TextStyle(color: Color(0xFF737E8C), fontSize: 12),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Chip(
                  label: Text(data['category'] as String? ?? 'Diğer'),
                  visualDensity: VisualDensity.compact,
                ),
                const Spacer(),
                const Icon(
                  Icons.verified_user_outlined,
                  size: 16,
                  color: Color(0xFF4C8A67),
                ),
                const SizedBox(width: 5),
                Text(
                  data['sellerName'] as String? ?? 'Doğrulanmış öğrenci',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF737E8C),
                  ),
                ),
              ],
            ),
            if ((data['contactEmail'] as String?)?.isNotEmpty == true)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => launchUrl(
                    Uri(scheme: 'mailto', path: data['contactEmail'] as String),
                  ),
                  icon: const Icon(Icons.mail_outline, size: 18),
                  label: const Text('Satıcıya e-posta gönder'),
                ),
              ),
            Align(
              alignment: Alignment.centerRight,
              child: PopupMenuButton<String>(
                tooltip: 'İlan işlemleri',
                onSelected: (value) {
                  if (value == 'report') {
                    onReport();
                  } else if (value == 'edit') {
                    onEdit();
                  } else {
                    onStatus(value);
                  }
                },
                itemBuilder: (_) => [
                  if (isOwner)
                    const PopupMenuItem(value: 'edit', child: Text('Düzenle')),
                  if (isOwner)
                    const PopupMenuItem(
                      value: 'reserved',
                      child: Text('Ayrıldı olarak işaretle'),
                    ),
                  if (isOwner)
                    const PopupMenuItem(value: 'sold', child: Text('Satıldı')),
                  if (isOwner)
                    const PopupMenuItem(
                      value: 'removed',
                      child: Text('İlanı kaldır'),
                    ),
                  if (!isOwner)
                    const PopupMenuItem(
                      value: 'report',
                      child: Text('İlanı bildir'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateListingScreen extends StatefulWidget {
  const _CreateListingScreen({required this.user});
  final User user;

  @override
  State<_CreateListingScreen> createState() => _CreateListingScreenState();
}

class _CreateListingScreenState extends State<_CreateListingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _name = TextEditingController();
  final _pickupLocation = TextEditingController(text: 'Çağış Kampüsü');
  String _category = 'Kitap';
  String _condition = 'İyi';
  bool _showEmail = false;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _price.dispose();
    _name.dispose();
    _pickupLocation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.collection('marketplaceListings').add({
        'title': _title.text.trim(),
        'description': _description.text.trim(),
        'condition': _condition,
        'pickupLocation': _pickupLocation.text.trim(),
        'category': _category,
        'price': num.parse(_price.text.trim().replaceAll(',', '.')),
        'sellerId': widget.user.uid,
        'sellerName': _name.text.trim(),
        'contactEmail': _showEmail ? widget.user.email : null,
        'status': 'active',
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(const Duration(days: 30)),
        ),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('İlan kaydedilemedi: $error')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Yeni ilan')),
    body: Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'İlan bilgileri',
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text('Yalnızca yasal, ikinci el ürünler için ilan oluştur.'),
          const SizedBox(height: 20),
          TextFormField(
            controller: _title,
            decoration: const InputDecoration(labelText: 'İlan başlığı'),
            maxLength: 70,
            validator: (v) => v == null || v.trim().length < 4
                ? 'En az 4 karakter yaz.'
                : null,
          ),
          DropdownButtonFormField<String>(
            initialValue: _condition,
            decoration: const InputDecoration(labelText: 'Ürün durumu'),
            items: const [
              DropdownMenuItem(value: 'Yeni', child: Text('Yeni')),
              DropdownMenuItem(value: 'İyi', child: Text('İyi')),
              DropdownMenuItem(
                value: 'Kullanılmış',
                child: Text('Kullanılmış'),
              ),
            ],
            onChanged: (value) => setState(() => _condition = value ?? 'İyi'),
          ),
          TextFormField(
            controller: _pickupLocation,
            decoration: const InputDecoration(
              labelText: 'Teslim buluşma noktası',
            ),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Bir teslim noktası yaz.'
                : null,
          ),
          TextFormField(
            controller: _description,
            decoration: const InputDecoration(labelText: 'Açıklama'),
            minLines: 3,
            maxLines: 5,
            maxLength: 500,
            validator: (v) => v == null || v.trim().length < 10
                ? 'Ürünü biraz daha açık anlat.'
                : null,
          ),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'Kategori'),
            items: _categories
                .skip(1)
                .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                .toList(),
            onChanged: (v) => setState(() => _category = v ?? 'Kitap'),
          ),
          TextFormField(
            controller: _price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Fiyat (₺)'),
            validator: (v) {
              final n = num.tryParse((v ?? '').replaceAll(',', '.'));
              return n == null || n < 0 || n > 1000000
                  ? 'Geçerli bir fiyat gir.'
                  : null;
            },
          ),
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'İlanlarda görünecek ad',
            ),
            maxLength: 40,
            validator: (v) =>
                v == null || v.trim().length < 2 ? 'Bir ad gir.' : null,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('E-posta adresimi ilanda göster'),
            subtitle: const Text('Kapalıysa iletişim bilgin paylaşılmaz.'),
            value: _showEmail,
            onChanged: (v) => setState(() => _showEmail = v),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _saving ? null : _submit,
            icon: const Icon(Icons.publish_outlined),
            label: Text(_saving ? 'Yayımlanıyor…' : 'İlanı yayımla'),
          ),
        ],
      ),
    ),
  );
}

class MyMarketplaceListingsScreen extends StatelessWidget {
  const MyMarketplaceListingsScreen({required this.user, super.key});
  final User user;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('İlanlarım')),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('marketplaceListings')
          .where('sellerId', isEqualTo: user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('İlanların alınamadı: ${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const Center(child: Text('Henüz ilan oluşturmadın.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data();
            return Card(
              child: ListTile(
                title: Text(data['title'] as String? ?? 'İsimsiz ilan'),
                subtitle: Text(
                  '${data['price'] ?? 0} ₺ · ${_listingStatus(data['status'] as String?)}',
                ),
                trailing: PopupMenuButton<String>(
                  tooltip: 'İlanı yönet',
                  onSelected: (value) async {
                    if (value == 'edit') {
                      await showDialog<void>(
                        context: context,
                        builder: (_) => _ListingEditorDialog(
                          reference: doc.reference,
                          initial: data,
                        ),
                      );
                    } else {
                      await doc.reference.update({
                        'status': value,
                        'updatedAt': FieldValue.serverTimestamp(),
                      });
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Düzenle')),
                    PopupMenuItem(value: 'active', child: Text('Yayına al')),
                    PopupMenuItem(value: 'reserved', child: Text('Ayrıldı')),
                    PopupMenuItem(value: 'sold', child: Text('Satıldı')),
                    PopupMenuItem(value: 'removed', child: Text('Kaldır')),
                  ],
                ),
              ),
            );
          },
        );
      },
    ),
  );
}

String _listingStatus(String? status) => switch (status) {
  'reserved' => 'Ayrıldı',
  'sold' => 'Satıldı',
  'removed' => 'Kaldırıldı',
  _ => 'Yayında',
};

class _ListingEditorDialog extends StatefulWidget {
  const _ListingEditorDialog({required this.reference, required this.initial});
  final DocumentReference<Map<String, dynamic>> reference;
  final Map<String, dynamic> initial;
  @override
  State<_ListingEditorDialog> createState() => _ListingEditorDialogState();
}

class _ListingEditorDialogState extends State<_ListingEditorDialog> {
  late final _title = TextEditingController(
    text: widget.initial['title'] as String? ?? '',
  );
  late final _description = TextEditingController(
    text: widget.initial['description'] as String? ?? '',
  );
  late final _price = TextEditingController(
    text: widget.initial['price']?.toString() ?? '',
  );
  late final _pickup = TextEditingController(
    text: widget.initial['pickupLocation'] as String? ?? '',
  );
  late String _condition = widget.initial['condition'] as String? ?? 'İyi';
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _price.dispose();
    _pickup.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final price = num.tryParse(_price.text.trim().replaceAll(',', '.'));
    final titleLength = _title.text.trim().length;
    final descriptionLength = _description.text.trim().length;
    final pickupLength = _pickup.text.trim().length;
    if (titleLength < 4 ||
        titleLength > 70 ||
        descriptionLength < 10 ||
        descriptionLength > 500 ||
        price == null ||
        price < 0 ||
        price > 1000000 ||
        pickupLength < 2 ||
        pickupLength > 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Başlık, açıklama, fiyat ve teslim noktası alanlarını kontrol et.',
          ),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.reference.update({
        'title': _title.text.trim(),
        'description': _description.text.trim(),
        'price': price,
        'condition': _condition,
        'pickupLocation': _pickup.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('İlan güncellenemedi: $error')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('İlanı düzenle'),
    content: SizedBox(
      width: 480,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _title,
              maxLength: 70,
              decoration: const InputDecoration(labelText: 'Başlık'),
            ),
            TextField(
              controller: _description,
              minLines: 2,
              maxLines: 5,
              maxLength: 500,
              decoration: const InputDecoration(labelText: 'Açıklama'),
            ),
            TextField(
              controller: _price,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Fiyat (₺)'),
            ),
            DropdownButtonFormField<String>(
              initialValue: _condition,
              decoration: const InputDecoration(labelText: 'Ürün durumu'),
              items: const [
                DropdownMenuItem(value: 'Yeni', child: Text('Yeni')),
                DropdownMenuItem(value: 'İyi', child: Text('İyi')),
                DropdownMenuItem(
                  value: 'Kullanılmış',
                  child: Text('Kullanılmış'),
                ),
              ],
              onChanged: (value) => setState(() => _condition = value ?? 'İyi'),
            ),
            TextField(
              controller: _pickup,
              maxLength: 100,
              decoration: const InputDecoration(
                labelText: 'Teslim buluşma noktası',
              ),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: const Text('İptal'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: Text(_saving ? 'Kaydediliyor…' : 'Kaydet'),
      ),
    ],
  );
}

class MarketplaceAccountScreen extends StatefulWidget {
  const MarketplaceAccountScreen({super.key});
  @override
  State<MarketplaceAccountScreen> createState() => _MarketAccountScreenState();
}

class _MarketAccountScreenState extends State<MarketplaceAccountScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  String _verificationType = 'current_student';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final auth = FirebaseAuth.instance;
      if (_register) {
        final credential = await auth.createUserWithEmailAndPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
        await credential.user!.sendEmailVerification();
        await FirebaseFirestore.instance
            .collection('marketplaceUsers')
            .doc(credential.user!.uid)
            .set({
              'email': credential.user!.email,
              'emailVerified': false,
              'verificationStatus': 'pending',
              'verificationType': _verificationType,
              'createdAt': FieldValue.serverTimestamp(),
            });
        await auth.signOut();
        if (mounted) {
          setState(
            () => _error = 'Doğrulama bağlantısı e-posta adresine gönderildi. Bağlantıyı açtıktan sonra tekrar giriş yap. Öğrenci doğrulama isteğin admin incelemesine alınacak.',
          );
        }
      } else {
        await auth.signInWithEmailAndPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
        if (mounted) Navigator.pop(context);
      }
    } on FirebaseAuthException catch (e) {
      setState(
        () => _error = switch (e.code) {
          'email-already-in-use' =>
            'Bu e-posta ile hesap zaten var. Giriş yapmayı dene.',
          'weak-password' => 'Daha güçlü bir parola seç.',
          'invalid-credential' => 'E-posta veya parola hatalı.',
          _ => e.message ?? 'İşlem tamamlanamadı.',
        },
      );
    } catch (e) {
      setState(() => _error = 'İşlem tamamlanamadı: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final signedInUser = FirebaseAuth.instance.currentUser;
    if (signedInUser != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Hesabım')),
        body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('marketplaceUsers')
              .doc(signedInUser.uid)
              .snapshots(),
          builder: (context, snapshot) {
            final profile = snapshot.data?.data() ?? const <String, dynamic>{};
            final status =
                profile['verificationStatus'] as String? ?? 'pending';
            final verified = profile['emailVerified'] == true;
            final statusText = status == 'approved' && verified
                ? 'Öğrenci doğrulaması tamamlandı'
                : !verified
                ? 'E-posta doğrulaması bekleniyor'
                : status == 'rejected'
                ? 'Öğrenci doğrulaması reddedildi'
                : 'Öğrenci doğrulaması inceleniyor';
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Icon(
                  Icons.account_circle_outlined,
                  size: 58,
                  color: Color(0xFF173D64),
                ),
                const SizedBox(height: 14),
                Text(
                  signedInUser.email ?? 'Hesap',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    leading: Icon(
                      status == 'approved' && verified
                          ? Icons.verified_outlined
                          : Icons.hourglass_top_rounded,
                    ),
                    title: Text(statusText),
                    subtitle: const Text(
                      'Pazar ve kayıp-buluntu paylaşımı için öğrenci onayı gerekir.',
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton.tonalIcon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          MyMarketplaceListingsScreen(user: signedInUser),
                    ),
                  ),
                  icon: const Icon(Icons.storefront_outlined),
                  label: const Text('İlanlarım'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    await FirebaseAuth.instance.signOut();
                    if (context.mounted) setState(() {});
                  },
                  icon: const Icon(Icons.logout),
                  label: const Text('Çıkış yap'),
                ),
              ],
            );
          },
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(_register ? 'Hesap oluştur' : 'Hesabına giriş'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Icon(
            Icons.verified_user_outlined,
            size: 46,
            color: Color(0xFF173D64),
          ),
          const SizedBox(height: 12),
          const Text(
            'BAÜN Mobil hesabın',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text(
            'Yemek, duyuru ve harita içerikleri için giriş gerekmez. Pazar bölümünde ilan vermek için e-posta doğrulaması ve öğrenci onayı gerekir.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 22),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'E-posta'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Parola (en az 8 karakter)',
            ),
          ),
          if (_register) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _verificationType,
              decoration: const InputDecoration(labelText: 'BAÜN ile ilişkin'),
              items: const [
                DropdownMenuItem(
                  value: 'current_student',
                  child: Text('Mevcut öğrenciyim'),
                ),
                DropdownMenuItem(
                  value: 'incoming_student',
                  child: Text('Üniversiteye başlayacağım'),
                ),
              ],
              onChanged: (value) => setState(
                () => _verificationType = value ?? 'current_student',
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: Text(
              _busy
                  ? 'Bekle…'
                  : _register
                  ? 'Hesap oluştur ve doğrula'
                  : 'Giriş yap',
            ),
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () => setState(() {
                    _register = !_register;
                    _error = null;
                  }),
            child: Text(
              _register ? 'Zaten hesabım var' : 'Hesabım yok, kayıt ol',
            ),
          ),
        ],
      ),
    );
  }
}

class _VerificationRequestScreen extends StatelessWidget {
  const _VerificationRequestScreen({required this.user});
  final User user;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Öğrenci doğrulaması')),
    body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('marketplaceUsers')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        final profile = snapshot.data?.data() ?? const <String, dynamic>{};
        final status = profile['verificationStatus'] as String? ?? 'pending';
        final emailVerified = profile['emailVerified'] == true;
        final (icon, title, detail) = switch (status) {
          'approved' when emailVerified => (
            Icons.verified,
            'Hesabın doğrulandı',
            'İlan oluşturmak için pazar bölümüne geri dön.',
          ),
          'approved' => (
            Icons.mark_email_unread_outlined,
            'E-postanı doğrula',
            'E-posta doğrulama bağlantısını açıp tekrar giriş yap.',
          ),
          'rejected' => (
            Icons.info_outline,
            'Doğrulama tamamlanamadı',
            'Proje ekibiyle iletişime geçerek hesabını incelet.',
          ),
          _ => (
            Icons.hourglass_top_rounded,
            'Doğrulama bekliyor',
            'E-posta adresin doğrulandı. Proje ekibi BAÜN öğrencisi veya yeni başlayacak öğrenci olduğunu kontrol ettikten sonra ilan verebilirsin.',
          ),
        };
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 56, color: const Color(0xFF173D64)),
                const SizedBox(height: 16),
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(detail, textAlign: TextAlign.center),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class _MessageState extends StatelessWidget {
  const _MessageState({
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
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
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
