import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../map/campus_facility.dart';
import '../map/campus_location.dart';
import 'admin_marketplace_verification_screen.dart';
import 'admin_marketplace_management_screen.dart';
import 'admin_ring_schedule_screen.dart';
import 'admin_campus_events_screen.dart';
import 'admin_lost_found_screen.dart';
import 'admin_university_knowledge_screen.dart';
import 'admin_campus_social_screen.dart';

class AdminLocationsScreen extends StatelessWidget {
  const AdminLocationsScreen({required this.user, super.key});

  final User user;

  @override
  Widget build(BuildContext context) {
    final adminDoc = FirebaseFirestore.instance
        .collection('adminUsers')
        .doc(user.uid);
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: adminDoc.get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData && !snapshot.hasError) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError || !snapshot.data!.exists) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Yönetici doğrulaması'),
              actions: [
                IconButton(
                  tooltip: 'Çıkış yap',
                  onPressed: () => FirebaseAuth.instance.signOut(),
                  icon: const Icon(Icons.logout),
                ),
              ],
            ),
            body: const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Bu hesap yönetici olarak tanımlanmamış. Erişim için proje yöneticisinin Firebase Console’da adminUsers koleksiyonuna bu hesabın UID’siyle bir kayıt eklemesi gerekir.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }
        return const _AdminLocationTabs();
      },
    );
  }
}

class _AdminLocationTabs extends StatelessWidget {
  const _AdminLocationTabs();

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 9,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('BAÜN Mobil Yönetim'),
        actions: [
          IconButton(
            tooltip: 'Çıkış yap',
            onPressed: () => FirebaseAuth.instance.signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
        bottom: const TabBar(
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [
            Tab(text: 'Yerleşkeler'),
            Tab(text: 'Çağış noktaları'),
            Tab(text: 'Pazar doğrulamaları'),
            Tab(text: 'Pazar yönetimi'),
            Tab(text: 'Ring saatleri'),
            Tab(text: 'Etkinlikler'),
            Tab(text: 'Kayıp-buluntu'),
            Tab(text: 'Asistan bilgileri'),
            Tab(text: 'Kampüs ağı'),
          ],
        ),
      ),
      body: const TabBarView(
        children: [
          _LocationList(collectionName: 'campusLocations', facilities: false),
          _LocationList(collectionName: 'campusFacilities', facilities: true),
          AdminMarketplaceVerificationScreen(),
          AdminMarketplaceManagementScreen(),
          AdminRingScheduleScreen(),
          AdminCampusEventsScreen(),
          AdminLostFoundScreen(),
          AdminUniversityKnowledgeScreen(),
          AdminCampusSocialScreen(),
        ],
      ),
    ),
  );
}

class _LocationList extends StatelessWidget {
  const _LocationList({required this.collectionName, required this.facilities});

  final String collectionName;
  final bool facilities;

  CollectionReference<Map<String, dynamic>> get _collection =>
      FirebaseFirestore.instance.collection(collectionName);

  Future<void> _seedDefaults() async {
    final batch = FirebaseFirestore.instance.batch();
    final locations = facilities ? const <CampusLocation>[] : campusLocations;
    final facilityEntries = facilities
        ? cagisFacilities
        : const <CampusFacility>[];
    for (var i = 0; i < locations.length; i++) {
      final value = locations[i];
      batch.set(_collection.doc('location_${i + 1}'), {
        'name': value.name,
        'address': value.address,
        'phone': value.phone,
        'latitude': value.coordinates?.latitude,
        'longitude': value.coordinates?.longitude,
        'units': value.units,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    for (var i = 0; i < facilityEntries.length; i++) {
      final value = facilityEntries[i];
      batch.set(_collection.doc('facility_${i + 1}'), {
        'name': value.name,
        'category': value.category,
        'address': value.address,
        'phone': value.phone,
        'hours': value.hours,
        'latitude': null,
        'longitude': null,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  Future<void> _edit(
    BuildContext context,
    String? id,
    Map<String, dynamic>? initial,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (context) => _LocationEditor(
        initial: initial ?? const {},
        facilities: facilities,
        onSave: (data) async {
          final document = id == null ? _collection.doc() : _collection.doc(id);
          await document.set({
            ...data,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _collection.orderBy('name').snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(child: Text('Veriler alınamadı: ${snapshot.error}'));
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final documents = snapshot.data!.docs;
      if (documents.isEmpty) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Bu koleksiyonda henüz kayıt yok.'),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () async {
                  try {
                    await _seedDefaults();
                  } catch (error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Başlangıç verileri yüklenemedi: $error',
                          ),
                        ),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.download_outlined),
                label: const Text('Başlangıç kayıtlarını yükle'),
              ),
            ],
          ),
        );
      }
      return ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: documents.length + 1,
        itemBuilder: (context, index) {
          if (index == documents.length) {
            return Align(
              alignment: Alignment.centerRight,
              child: FloatingActionButton.extended(
                onPressed: () => _edit(context, null, null),
                icon: const Icon(Icons.add_location_alt_outlined),
                label: const Text('Yeni kayıt'),
              ),
            );
          }
          final doc = documents[index];
          final data = doc.data();
          final lat = data['latitude'];
          final lon = data['longitude'];
          return Card(
            child: ListTile(
              leading: Icon(
                facilities
                    ? Icons.place_outlined
                    : Icons.location_city_outlined,
              ),
              title: Text(data['name'] as String? ?? 'İsimsiz kayıt'),
              subtitle: Text(
                [
                  data['phone'] ?? '',
                  if (lat is num && lon is num)
                    '${lat.toStringAsFixed(5)}, ${lon.toStringAsFixed(5)}'
                  else
                    'Konum seçilmemiş',
                ].where((value) => value.isNotEmpty).join(' · '),
              ),
              trailing: IconButton(
                tooltip: 'Düzenle',
                onPressed: () => _edit(context, doc.id, data),
                icon: const Icon(Icons.edit_outlined),
              ),
            ),
          );
        },
      );
    },
  );
}

class _LocationEditor extends StatefulWidget {
  const _LocationEditor({
    required this.initial,
    required this.facilities,
    required this.onSave,
  });

  final Map<String, dynamic> initial;
  final bool facilities;
  final Future<void> Function(Map<String, dynamic>) onSave;

  @override
  State<_LocationEditor> createState() => _LocationEditorState();
}

class _LocationEditorState extends State<_LocationEditor> {
  late final _name = TextEditingController(
    text: widget.initial['name'] as String? ?? '',
  );
  late final _address = TextEditingController(
    text: widget.initial['address'] as String? ?? '',
  );
  late final _phone = TextEditingController(
    text: widget.initial['phone'] as String? ?? '',
  );
  late final _latitude = TextEditingController(
    text: widget.initial['latitude']?.toString() ?? '',
  );
  late final _longitude = TextEditingController(
    text: widget.initial['longitude']?.toString() ?? '',
  );
  late final _category = TextEditingController(
    text: widget.initial['category'] as String? ?? 'Hizmetler',
  );
  late final _hours = TextEditingController(
    text: widget.initial['hours'] as String? ?? '',
  );
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _phone.dispose();
    _latitude.dispose();
    _longitude.dispose();
    _category.dispose();
    _hours.dispose();
    super.dispose();
  }

  Future<void> _pickOnMap() async {
    final start = LatLng(
      double.tryParse(_latitude.text) ?? 39.5412592,
      double.tryParse(_longitude.text) ?? 28.0069744,
    );
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setMapState) => AlertDialog(
          title: const Text('Haritaya dokunarak konum seç'),
          content: SizedBox(
            width: 650,
            height: 480,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: start,
                initialZoom: 14,
                onTap: (_, point) {
                  _latitude.text = point.latitude.toStringAsFixed(7);
                  _longitude.text = point.longitude.toStringAsFixed(7);
                  setMapState(() {});
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'flutter_application_1',
                ),
                if (_latitude.text.isNotEmpty && _longitude.text.isNotEmpty)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: LatLng(
                          double.tryParse(_latitude.text) ?? start.latitude,
                          double.tryParse(_longitude.text) ?? start.longitude,
                        ),
                        width: 40,
                        height: 40,
                        child: const Icon(
                          Icons.location_on,
                          color: Colors.red,
                          size: 38,
                        ),
                      ),
                    ],
                  ),
                const RichAttributionWidget(
                  attributions: [
                    TextSourceAttribution('© OpenStreetMap contributors'),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tamam'),
            ),
          ],
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _save() async {
    final lat = double.tryParse(_latitude.text.trim());
    final lon = double.tryParse(_longitude.text.trim());
    if (_name.text.trim().isEmpty || (lat == null) != (lon == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Ad zorunlu; koordinat giriyorsan enlem ve boylamı birlikte gir.',
          ),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.onSave({
        'name': _name.text.trim(),
        'address': _address.text.trim(),
        'phone': _phone.text.trim(),
        'latitude': lat,
        'longitude': lon,
        if (widget.facilities) 'category': _category.text.trim(),
        if (widget.facilities) 'hours': _hours.text.trim(),
      });
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Kaydedilemedi: $error')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.initial.isEmpty ? 'Yeni kayıt' : 'Kaydı düzenle'),
    content: SizedBox(
      width: 520,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Ad'),
            ),
            if (widget.facilities)
              TextField(
                controller: _category,
                decoration: const InputDecoration(labelText: 'Kategori'),
              ),
            TextField(
              controller: _address,
              decoration: const InputDecoration(labelText: 'Adres'),
            ),
            TextField(
              controller: _phone,
              decoration: const InputDecoration(labelText: 'Telefon'),
            ),
            if (widget.facilities)
              TextField(
                controller: _hours,
                decoration: const InputDecoration(labelText: 'Çalışma saati'),
              ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _latitude,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Enlem'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _longitude,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Boylam'),
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _pickOnMap,
                icon: const Icon(Icons.map_outlined),
                label: const Text('Haritadan konum seç'),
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
        child: _saving
            ? const CircularProgressIndicator()
            : const Text('Kaydet'),
      ),
    ],
  );
}
