import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../campus_life/campus_social_post.dart';

class AdminCampusSocialScreen extends StatelessWidget {
  const AdminCampusSocialScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Column(
      children: [
        const TabBar(
          tabs: [
            Tab(icon: Icon(Icons.dynamic_feed_outlined), text: 'Paylaşımlar'),
            Tab(icon: Icon(Icons.flag_outlined), text: 'Bildirimler'),
          ],
        ),
        Expanded(
          child: const TabBarView(
            children: [_SocialPostModeration(), _SocialReportModeration()],
          ),
        ),
      ],
    ),
  );
}

class _SocialPostModeration extends StatelessWidget {
  const _SocialPostModeration();

  @override
  Widget build(BuildContext context) => StreamBuilder<
    QuerySnapshot<Map<String, dynamic>>
  >(
    stream: FirebaseFirestore.instance
        .collection('campusSocialPosts')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(child: Text('Paylaşımlar alınamadı: ${snapshot.error}'));
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final posts = snapshot.data!.docs;
      if (posts.isEmpty) {
        return const Center(child: Text('Henüz kampüs paylaşımı yok.'));
      }
      return ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: posts.length,
        itemBuilder: (context, index) {
          final document = posts[index];
          final post = CampusSocialPost.fromDocument(document);
          final status = document.data()['status'] as String? ?? 'active';
          return Card(
            child: ListTile(
              isThreeLine: true,
              title: Text('${campusPostCategoryLabel(post.category)} · ${post.authorName}'),
              subtitle: Text('$status · ${post.text}', maxLines: 3, overflow: TextOverflow.ellipsis),
              trailing: PopupMenuButton<String>(
                onSelected: (value) async {
                  await document.reference.update({
                    'status': value,
                    'updatedAt': FieldValue.serverTimestamp(),
                  });
                },
                itemBuilder: (_) => [
                  if (status == 'active')
                    const PopupMenuItem(value: 'hidden', child: Text('Akıştan kaldır')),
                  if (status != 'active')
                    const PopupMenuItem(value: 'active', child: Text('Tekrar yayımla')),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

class _SocialReportModeration extends StatelessWidget {
  const _SocialReportModeration();

  @override
  Widget build(BuildContext context) => StreamBuilder<
    QuerySnapshot<Map<String, dynamic>>
  >(
    stream: FirebaseFirestore.instance
        .collection('campusSocialReports')
        .where('status', isEqualTo: 'open')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots(),
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(child: Text('Bildirimler alınamadı: ${snapshot.error}'));
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final reports = snapshot.data!.docs;
      if (reports.isEmpty) {
        return const Center(child: Text('İncelenmeyi bekleyen bildirim yok.'));
      }
      return ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: reports.length,
        itemBuilder: (context, index) {
          final reportDocument = reports[index];
          final report = reportDocument.data();
          final postId = report['postId'] as String? ?? '';
          return Card(
            child: ListTile(
              title: Text(report['reason'] as String? ?? 'Bildirim'),
              subtitle: Text('Paylaşım: $postId'),
              trailing: PopupMenuButton<String>(
                onSelected: (value) async {
                  if (value == 'hide') {
                    await FirebaseFirestore.instance
                        .collection('campusSocialPosts')
                        .doc(postId)
                        .update({
                          'status': 'hidden',
                          'updatedAt': FieldValue.serverTimestamp(),
                        });
                  }
                  await reportDocument.reference.update({
                    'status': value == 'dismiss' ? 'dismissed' : 'reviewed',
                    'reviewedAt': FieldValue.serverTimestamp(),
                  });
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'hide', child: Text('Paylaşımı kaldır ve incele')),
                  PopupMenuItem(value: 'dismiss', child: Text('İşlem gerekmiyor')),
                  PopupMenuItem(value: 'review', child: Text('İncelendi olarak işaretle')),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}
