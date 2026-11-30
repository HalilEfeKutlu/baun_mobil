import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminRingScheduleScreen extends StatelessWidget {
  const AdminRingScheduleScreen({super.key});

  CollectionReference<Map<String, dynamic>> get _routes =>
      FirebaseFirestore.instance.collection('ringRoutes');

  @override
  Widget build(BuildContext context) => Scaffold(
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => _edit(context),
      icon: const Icon(Icons.add),
      label: const Text('Ring seferi ekle'),
    ),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _routes.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Ring seferleri alınamadı: ${snapshot.error}'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Henüz ring saati yok. Öğrencilerin geri sayımını göstermek için sefer saatlerini buradan ekle.',
              ),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data();
            final times = (data['times'] as List<dynamic>? ?? const []).join(
              ' · ',
            );
            return Card(
              child: ListTile(
                leading: const Icon(Icons.directions_bus_outlined),
                title: Text(data['name'] as String? ?? 'Kampüs içi ring'),
                subtitle: Text(
                  '${data['origin'] ?? ''} → ${data['destination'] ?? ''}\n$times',
                ),
                isThreeLine: true,
                onTap: () => _edit(context, doc.id, data),
                trailing: PopupMenuButton<String>(
                  tooltip: 'Sefer işlemleri',
                  onSelected: (value) {
                    if (value == 'edit') {
                      _edit(context, doc.id, data);
                    }
                    if (value == 'delete') {
                      _delete(context, doc.reference);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Düzenle')),
                    PopupMenuItem(value: 'delete', child: Text('Sil')),
                  ],
                ),
              ),
            );
          },
        );
      },
    ),
  );

  Future<void> _edit(
    BuildContext context, [
    String? id,
    Map<String, dynamic>? data,
  ]) async {
    final name = TextEditingController(
      text: data?['name'] as String? ?? 'Kampüs içi ring',
    );
    final origin = TextEditingController(
      text: data?['origin'] as String? ?? 'KYK',
    );
    final destination = TextEditingController(
      text: data?['destination'] as String? ?? 'Çağış Kampüsü',
    );
    final times = TextEditingController(
      text: (data?['times'] as List<dynamic>? ?? const []).join('\n'),
    );
    var weekdays = (data?['weekdays'] as List<dynamic>? ?? const <int>[])
        .whereType<num>()
        .map((n) => n.toInt())
        .toSet();
    final formKey = GlobalKey<FormState>();
    final save = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            id == null ? 'Ring seferi ekle' : 'Ring seferini düzenle',
          ),
          content: SizedBox(
            width: 500,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: name,
                      decoration: const InputDecoration(labelText: 'Sefer adı'),
                      validator: _required,
                    ),
                    TextFormField(
                      controller: origin,
                      decoration: const InputDecoration(
                        labelText: 'Kalkış noktası',
                      ),
                      validator: _required,
                    ),
                    TextFormField(
                      controller: destination,
                      decoration: const InputDecoration(
                        labelText: 'Güzergâh / varış',
                      ),
                      validator: _required,
                    ),
                    TextFormField(
                      controller: times,
                      minLines: 4,
                      maxLines: 8,
                      decoration: const InputDecoration(
                        labelText: 'Kalkış saatleri',
                        hintText: '08:00\n08:30\n09:00',
                        helperText: 'Her satıra bir saat yaz (24 saat biçimi).',
                      ),
                      validator: (value) {
                        final values = _enteredTimes(value ?? '');
                        if (values.isEmpty) {
                          return 'En az bir kalkış saati gir.';
                        }
                        if (values.any((time) => !_validTime.hasMatch(time))) {
                          return 'Saatleri 08:30 biçiminde yaz.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Sefer günleri'),
                    ),
                    Wrap(
                      spacing: 4,
                      children: [
                        for (final entry in const [
                          (1, 'Pzt'),
                          (2, 'Sal'),
                          (3, 'Çar'),
                          (4, 'Per'),
                          (5, 'Cum'),
                          (6, 'Cmt'),
                          (7, 'Paz'),
                        ])
                          FilterChip(
                            label: Text(entry.$2),
                            selected: weekdays.contains(entry.$1),
                            onSelected: (selected) => setDialogState(() {
                              selected
                                  ? weekdays.add(entry.$1)
                                  : weekdays.remove(entry.$1);
                            }),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('İptal'),
            ),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                if (weekdays.isEmpty) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(content: Text('En az bir sefer günü seç.')),
                  );
                  return;
                }
                Navigator.pop(dialogContext, {
                  'name': name.text.trim(),
                  'origin': origin.text.trim(),
                  'destination': destination.text.trim(),
                  'times': _parseTimes(times.text),
                  'weekdays': weekdays.toList()..sort(),
                });
              },
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    origin.dispose();
    destination.dispose();
    times.dispose();
    if (save == null) return;
    try {
      final ref = id == null ? _routes.doc() : _routes.doc(id);
      await ref.set({
        ...save,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ring seferi kaydedilemedi: $error')),
        );
      }
    }
  }

  Future<void> _delete(
    BuildContext context,
    DocumentReference<Map<String, dynamic>> ref,
  ) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ring seferini sil?'),
        content: const Text(
          'Bu sefer öğrencilerin ring ekranından kaldırılır.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (yes == true) {
      await ref.delete();
    }
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Bu alan gerekli.' : null;

  List<String> _parseTimes(String input) {
    final values = _enteredTimes(input).toSet().toList()..sort();
    return values;
  }

  List<String> _enteredTimes(String input) => input
      .split(RegExp(r'[\n,; ]+'))
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .toList();

  static final _validTime = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');
}
