import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminMarketplaceVerificationScreen extends StatelessWidget {
  const AdminMarketplaceVerificationScreen({super.key});

  @override
  Widget build(
    BuildContext context,
  ) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance
        .collection('marketplaceUsers')
        .where('verificationStatus', isEqualTo: 'pending')
        .snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(
          child: Text('Doğrulama istekleri yüklenemedi: ${snapshot.error}'),
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final docs = snapshot.data!.docs;
      if (docs.isEmpty) {
        return const Center(
          child: Text('Bekleyen öğrenci doğrulama isteği yok.'),
        );
      }
      return ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: docs.length,
        itemBuilder: (context, index) {
          final doc = docs[index];
          final data = doc.data();
          return Card(
            child: ListTile(
              leading: const Icon(Icons.person_search_outlined),
              title: Text(
                '${data['verificationType'] == 'incoming_student' ? 'Aday öğrenci' : 'Mevcut öğrenci'} · ${data['email'] as String? ?? 'E-posta yok'}',
              ),
              subtitle: Text(
                'E-posta: ${data['emailVerified'] == true ? 'doğrulandı' : 'henüz doğrulanmadı'}\nBaşvuru: ${_date(data['createdAt'])}',
              ),
              isThreeLine: true,
              trailing: Wrap(
                spacing: 4,
                children: [
                  IconButton(
                    tooltip: 'Doğrula',
                    icon: Icon(
                      Icons.check_circle_outline,
                      color: data['emailVerified'] == true
                          ? Colors.green
                          : Colors.grey,
                    ),
                    onPressed: data['emailVerified'] == true
                        ? () => _setStatus(context, doc.reference, 'approved')
                        : null,
                  ),
                  IconButton(
                    tooltip: 'Reddet',
                    icon: const Icon(Icons.cancel_outlined, color: Colors.red),
                    onPressed: () =>
                        _setStatus(context, doc.reference, 'rejected'),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );

  static String _date(dynamic value) => value is Timestamp
      ? '${value.toDate().day}.${value.toDate().month}.${value.toDate().year}'
      : '—';

  static Future<void> _setStatus(
    BuildContext context,
    DocumentReference<Map<String, dynamic>> ref,
    String status,
  ) async {
    if (status == 'approved') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Öğrencilik durumunu onayla'),
          content: const Text(
            'Başvuruyu yalnızca BAÜN öğrencisi veya üniversiteye başlayacak kişi olduğunu güvenilir bir kaynaktan kontrol ettiysen onayla.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Onayla'),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;
    }
    try {
      await ref.update({
        'verificationStatus': status,
        'reviewedAt': FieldValue.serverTimestamp(),
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              status == 'approved'
                  ? 'Öğrenci hesabı doğrulandı.'
                  : 'Başvuru reddedildi.',
            ),
          ),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('İşlem yapılamadı: $error')));
      }
    }
  }
}
