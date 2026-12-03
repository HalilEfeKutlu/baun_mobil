import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../campus_life/campus_event.dart';

class AdminCampusEventsScreen extends StatelessWidget {
  const AdminCampusEventsScreen({super.key});

  CollectionReference<Map<String, dynamic>> get _events =>
      FirebaseFirestore.instance.collection('campusEvents');

  @override
  Widget build(BuildContext context) => Scaffold(
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => _edit(context),
      icon: const Icon(Icons.add),
      label: const Text('Etkinlik ekle'),
    ),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _events.orderBy('startsAt').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Etkinlikler alınamadı: ${snapshot.error}'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final events = snapshot.data!.docs;
        if (events.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Henüz kampüs etkinliği yok. İlk etkinliği ekleyebilirsin.',
              ),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          itemCount: events.length,
          itemBuilder: (context, index) {
            final document = events[index];
            final event = CampusEvent.fromDocument(document);
            return Card(
              child: ListTile(
                title: Text(event.title),
                subtitle: Text(
                  '${formatCampusDateTime(event.startsAt)} · ${event.location}',
                ),
                isThreeLine: false,
                onTap: () => _edit(context, document.id, document.data()),
                trailing: PopupMenuButton<String>(
                  tooltip: 'Etkinlik işlemleri',
                  onSelected: (value) {
                    if (value == 'edit') {
                      _edit(context, document.id, document.data());
                    }
                    if (value == 'delete') {
                      _delete(context, document.reference);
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
    final title = TextEditingController(text: data?['title'] as String? ?? '');
    final description = TextEditingController(
      text: data?['description'] as String? ?? '',
    );
    final location = TextEditingController(
      text: data?['location'] as String? ?? '',
    );
    final timestamp = data?['startsAt'];
    var startsAt = timestamp is Timestamp
        ? timestamp.toDate()
        : DateTime.now().add(const Duration(days: 1));
    final formKey = GlobalKey<FormState>();

    final values = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(id == null ? 'Etkinlik ekle' : 'Etkinliği düzenle'),
          content: SizedBox(
            width: 480,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: title,
                      maxLength: 80,
                      decoration: const InputDecoration(
                        labelText: 'Etkinlik adı',
                      ),
                      validator: _required,
                    ),
                    TextFormField(
                      controller: description,
                      minLines: 2,
                      maxLines: 5,
                      maxLength: 500,
                      decoration: const InputDecoration(labelText: 'Açıklama'),
                    ),
                    TextFormField(
                      controller: location,
                      maxLength: 100,
                      decoration: const InputDecoration(labelText: 'Yer'),
                      validator: _required,
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: startsAt.isBefore(DateTime.now())
                              ? DateUtils.dateOnly(DateTime.now())
                              : startsAt,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(
                            const Duration(days: 730),
                          ),
                        );
                        if (date == null || !context.mounted) return;
                        final time = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.fromDateTime(startsAt),
                        );
                        if (time == null) return;
                        setDialogState(
                          () => startsAt = DateTime(
                            date.year,
                            date.month,
                            date.day,
                            time.hour,
                            time.minute,
                          ),
                        );
                      },
                      icon: const Icon(Icons.calendar_month_outlined),
                      label: Text(formatCampusDateTime(startsAt)),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                if (!startsAt.isAfter(DateTime.now())) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Etkinlik ileri bir tarih ve saatte olmalı.',
                      ),
                    ),
                  );
                  return;
                }
                Navigator.pop(dialogContext, {
                  'title': title.text.trim(),
                  'description': description.text.trim(),
                  'location': location.text.trim(),
                  'startsAt': Timestamp.fromDate(startsAt),
                });
              },
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
    title.dispose();
    description.dispose();
    location.dispose();
    if (values == null) return;

    try {
      final reference = id == null ? _events.doc() : _events.doc(id);
      await reference.set({
        ...values,
        'createdAt': data?['createdAt'] ?? FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Etkinlik kaydedilemedi: $error')),
        );
      }
    }
  }

  Future<void> _delete(
    BuildContext context,
    DocumentReference<Map<String, dynamic>> reference,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Etkinliği sil?'),
        content: const Text('Bu etkinlik öğrenci ekranından kaldırılacak.'),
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
    if (confirmed == true) await reference.delete();
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Bu alan gerekli.' : null;
}
