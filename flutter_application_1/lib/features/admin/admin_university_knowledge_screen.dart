import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminUniversityKnowledgeScreen extends StatelessWidget {
  const AdminUniversityKnowledgeScreen({super.key});

  CollectionReference<Map<String, dynamic>> get _knowledge =>
      FirebaseFirestore.instance.collection('universityKnowledgeBase');

  @override
  Widget build(BuildContext context) => Scaffold(
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => _edit(context),
      icon: const Icon(Icons.add),
      label: const Text('Bilgi ekle'),
    ),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _knowledge.limit(200).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Bilgiler alınamadı: ${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final entries = snapshot.data!.docs.toList()
          ..sort((a, b) {
            final aUpdated = a.data()['updatedAt'];
            final bUpdated = b.data()['updatedAt'];
            final aDate = aUpdated is Timestamp ? aUpdated.toDate() : DateTime(2000);
            final bDate = bUpdated is Timestamp ? bUpdated.toDate() : DateTime(2000);
            return bDate.compareTo(aDate);
          });
        if (entries.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Henüz asistan bilgisi yok. Fakülte kuralları, AKTS ve başvuru tarihlerini resmî kaynakla ekleyebilirsin.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 88),
          itemCount: entries.length,
          itemBuilder: (context, index) {
            final document = entries[index];
            final data = document.data();
            final published = data['published'] == true;
            return Card(
              child: ListTile(
                leading: Icon(
                  published ? Icons.check_circle_outline : Icons.edit_note,
                  color: published ? const Color(0xFF4C8A67) : null,
                ),
                title: Text(data['question'] as String? ?? 'Başlıksız bilgi'),
                subtitle: Text(
                  '${published ? 'Yayında' : 'Taslak'} · ${data['sourceTitle'] ?? 'Kaynak eklenmedi'}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => _edit(context, document.id, data),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) async {
                    if (value == 'toggle') {
                      await document.reference.update({
                        'published': !published,
                        'updatedAt': FieldValue.serverTimestamp(),
                      });
                    }
                    if (value == 'delete') {
                      await document.reference.delete();
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'toggle',
                      child: Text(published ? 'Taslağa al' : 'Yayımla'),
                    ),
                    const PopupMenuItem(value: 'delete', child: Text('Sil')),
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
    Map<String, dynamic>? initial,
  ]) async {
    final question = TextEditingController(
      text: initial?['question'] as String? ?? '',
    );
    final answer = TextEditingController(
      text: initial?['answer'] as String? ?? '',
    );
    final keywords = TextEditingController(
      text: (initial?['keywords'] as List?)?.whereType<String>().join(', ') ?? '',
    );
    final sourceTitle = TextEditingController(
      text: initial?['sourceTitle'] as String? ?? '',
    );
    final sourceUrl = TextEditingController(
      text: initial?['sourceUrl'] as String? ?? '',
    );
    var published = initial?['published'] == true;
    final formKey = GlobalKey<FormState>();
    final values = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(id == null ? 'Asistan bilgisi ekle' : 'Bilgiyi düzenle'),
          content: SizedBox(
            width: 520,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: question,
                      maxLength: 120,
                      decoration: const InputDecoration(
                        labelText: 'Öğrencinin sorabileceği başlık',
                      ),
                      validator: _required,
                    ),
                    TextFormField(
                      controller: answer,
                      minLines: 4,
                      maxLines: 9,
                      maxLength: 2500,
                      decoration: const InputDecoration(
                        labelText: 'Doğrulanmış yanıt',
                        alignLabelWithHint: true,
                      ),
                      validator: _required,
                    ),
                    TextFormField(
                      controller: keywords,
                      maxLength: 200,
                      decoration: const InputDecoration(
                        labelText: 'Anahtar kelimeler (virgülle ayır)',
                      ),
                    ),
                    TextFormField(
                      controller: sourceTitle,
                      maxLength: 100,
                      decoration: const InputDecoration(labelText: 'Kaynak adı'),
                    ),
                    TextFormField(
                      controller: sourceUrl,
                      keyboardType: TextInputType.url,
                      maxLength: 300,
                      decoration: const InputDecoration(
                        labelText: 'Resmî kaynak bağlantısı (https)',
                      ),
                      validator: _sourceUrlValidator,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Öğrenci asistanında yayımla'),
                      value: published,
                      onChanged: (value) =>
                          setDialogState(() => published = value),
                    ),
                    const Text(
                      'Yalnızca üniversitenin/fakültenin doğrulanmış ve güncel bilgisini ekle. Eski dönem tarihi içeren yanıtları düzenli olarak gözden geçir.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF737E8C)),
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
                Navigator.pop(dialogContext, {
                  'question': question.text.trim(),
                  'answer': answer.text.trim(),
                  'keywords': keywords.text
                      .split(',')
                      .map((value) => value.trim())
                      .where((value) => value.isNotEmpty)
                      .take(20)
                      .toList(),
                  'sourceTitle': sourceTitle.text.trim(),
                  'sourceUrl': sourceUrl.text.trim(),
                  'published': published,
                });
              },
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
    question.dispose();
    answer.dispose();
    keywords.dispose();
    sourceTitle.dispose();
    sourceUrl.dispose();
    if (values == null) return;
    try {
      final reference = id == null ? _knowledge.doc() : _knowledge.doc(id);
      await reference.set({
        ...values,
        'createdAt': initial?['createdAt'] ?? FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Bilgi kaydedilemedi: $error')),
        );
      }
    }
  }

  static String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'Bu alan zorunlu.' : null;

  static String? _sourceUrlValidator(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final uri = Uri.tryParse(value.trim());
    if (uri == null ||
        uri.scheme != 'https' ||
        (uri.host != 'balikesir.edu.tr' &&
            !uri.host.endsWith('.balikesir.edu.tr'))) {
      return 'balikesir.edu.tr alan adındaki https bağlantısı olmalı.';
    }
    return null;
  }
}
