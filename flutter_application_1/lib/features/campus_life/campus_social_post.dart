import 'package:cloud_firestore/cloud_firestore.dart';

class CampusSocialPost {
  const CampusSocialPost({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.category,
    required this.text,
    this.createdAt,
  });

  final String id;
  final String authorId;
  final String authorName;
  final String category;
  final String text;
  final DateTime? createdAt;

  factory CampusSocialPost.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    final createdAt = data['createdAt'];
    return CampusSocialPost(
      id: document.id,
      authorId: data['authorId'] as String? ?? '',
      authorName: data['authorName'] as String? ?? 'BAÜN Öğrencisi',
      category: data['category'] as String? ?? 'general',
      text: data['text'] as String? ?? '',
      createdAt: createdAt is Timestamp ? createdAt.toDate() : null,
    );
  }
}

String campusPostCategoryLabel(String category) => switch (category) {
  'question' => 'Soru',
  'study' => 'Ders çalışma',
  'event' => 'Etkinlik',
  _ => 'Genel',
};
