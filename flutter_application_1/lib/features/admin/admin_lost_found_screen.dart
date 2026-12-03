import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../campus_life/lost_found_post.dart';

class AdminLostFoundScreen extends StatelessWidget {
  const AdminLostFoundScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: const TabBar(
        tabs: [
          Tab(text: 'Paylaşımlar'),
          Tab(text: 'Bildirimler'),
        ],
      ),
      body: const TabBarView(
        children: [_AdminLostFoundPosts(), _AdminLostFoundReports()],
      ),
    ),
  );
}

class _AdminLostFoundPosts extends StatelessWidget {
  const _AdminLostFoundPosts();

  @override
  Widget build(
    BuildContext context,
  ) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.collection('lostFoundPosts').snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(child: Text('Paylaşımlar alınamadı: ${snapshot.error}'));
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final posts = snapshot.data!.docs;
      if (posts.isEmpty) {
        return const Center(child: Text('Henüz kayıp-buluntu paylaşımı yok.'));
      }
      return ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: posts.length,
        itemBuilder: (context, index) {
          final post = LostFoundPost.fromDocument(posts[index]);
          return Card(
            child: ListTile(
              title: Text(
                '${post.kind == 'lost' ? 'Kayboldu' : 'Bulundu'} · ${post.title}',
              ),
              subtitle: Text(
                '${post.status} · ${post.location} · ${post.posterName}',
              ),
              trailing: PopupMenuButton<String>(
                tooltip: 'Paylaşımı yönet',
                onSelected: (value) async {
                  if (value == 'delete') {
                    await posts[index].reference.delete();
                  } else {
                    await posts[index].reference.update({
                      'status': value,
                      'updatedAt': FieldValue.serverTimestamp(),
                    });
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'active', child: Text('Yayına al')),
                  PopupMenuItem(value: 'resolved', child: Text('Çözüldü')),
                  PopupMenuItem(value: 'removed', child: Text('Kaldır')),
                  PopupMenuItem(value: 'delete', child: Text('Kalıcı sil')),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

class _AdminLostFoundReports extends StatelessWidget {
  const _AdminLostFoundReports();

  @override
  Widget build(
    BuildContext context,
  ) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance
        .collection('lostFoundReports')
        .orderBy('createdAt', descending: true)
        .snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(child: Text('Bildirimler alınamadı: ${snapshot.error}'));
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final reports = snapshot.data!.docs
          .where((document) => document.data()['status'] == 'open')
          .toList();
      if (reports.isEmpty) {
        return const Center(child: Text('İncelenmeyi bekleyen bildirim yok.'));
      }
      return ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: reports.length,
        itemBuilder: (context, index) {
          final document = reports[index];
          final report = document.data();
          return Card(
            child: ListTile(
              title: Text(report['reason'] as String? ?? 'Bildirim'),
              subtitle: Text('Paylaşım: ${report['postId'] ?? ''}'),
              trailing: PopupMenuButton<String>(
                tooltip: 'Bildirimi yönet',
                onSelected: (status) => document.reference.update({
                  'status': status,
                  'reviewedAt': FieldValue.serverTimestamp(),
                }),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'reviewed', child: Text('İncelendi')),
                  PopupMenuItem(
                    value: 'dismissed',
                    child: Text('İşlem gerekmiyor'),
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
