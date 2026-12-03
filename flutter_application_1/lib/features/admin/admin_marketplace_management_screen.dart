import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AdminMarketplaceManagementScreen extends StatelessWidget {
  const AdminMarketplaceManagementScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(
        bottom: const TabBar(
          tabs: [
            Tab(text: 'İlanlar'),
            Tab(text: 'Şikâyetler'),
          ],
        ),
      ),
      body: const TabBarView(children: [_Listings(), _Reports()]),
    ),
  );
}

class _Listings extends StatelessWidget {
  const _Listings();
  @override
  Widget build(
    BuildContext context,
  ) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance
        .collection('marketplaceListings')
        .where('status', whereIn: const ['active', 'reserved'])
        .snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(child: Text('İlanlar alınamadı: ${snapshot.error}'));
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final docs = snapshot.data!.docs;
      if (docs.isEmpty) return const Center(child: Text('Yayındaki ilan yok.'));
      return ListView.builder(
        itemCount: docs.length,
        itemBuilder: (context, index) {
          final doc = docs[index];
          final data = doc.data();
          return ListTile(
            title: Text(data['title'] as String? ?? 'İsimsiz ilan'),
            subtitle: Text(
              '${data['sellerName'] ?? ''} · ${data['status'] ?? ''}',
            ),
            trailing: IconButton(
              tooltip: 'Yayından kaldır',
              icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
              onPressed: () => doc.reference.update({
                'status': 'removed',
                'updatedAt': FieldValue.serverTimestamp(),
              }),
            ),
          );
        },
      );
    },
  );
}

class _Reports extends StatelessWidget {
  const _Reports();
  @override
  Widget build(
    BuildContext context,
  ) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance
        .collection('marketplaceReports')
        .where('status', isEqualTo: 'open')
        .snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(child: Text('Şikâyetler alınamadı: ${snapshot.error}'));
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final docs = snapshot.data!.docs;
      if (docs.isEmpty) return const Center(child: Text('Açık şikâyet yok.'));
      return ListView.builder(
        itemCount: docs.length,
        itemBuilder: (context, index) {
          final doc = docs[index];
          final data = doc.data();
          return Card(
            child: ListTile(
              title: Text(data['reason'] as String? ?? 'Bildirim'),
              subtitle: Text(
                'İlan: ${data['listingId'] ?? ''} · Bildiren: ${data['reporterId'] ?? ''}',
              ),
              trailing: Wrap(
                children: [
                  IconButton(
                    tooltip: 'İlanı kaldır ve kapat',
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () async {
                      final listingId = data['listingId'] as String?;
                      if (listingId != null) {
                        await FirebaseFirestore.instance
                            .collection('marketplaceListings')
                            .doc(listingId)
                            .update({
                              'status': 'removed',
                              'updatedAt': FieldValue.serverTimestamp(),
                            });
                      }
                      await doc.reference.update({
                        'status': 'resolved_removed',
                      });
                    },
                  ),
                  IconButton(
                    tooltip: 'Şikâyeti kapat',
                    icon: const Icon(Icons.check_circle_outline),
                    onPressed: () =>
                        doc.reference.update({'status': 'resolved_dismissed'}),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
