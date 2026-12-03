import 'package:cloud_firestore/cloud_firestore.dart';

class LostFoundPost {
  const LostFoundPost({
    required this.id,
    required this.kind,
    required this.title,
    required this.description,
    required this.location,
    required this.occurredAt,
    required this.ownerId,
    required this.posterName,
    required this.contactEmail,
    required this.status,
    required this.createdAt,
    required this.expiresAt,
  });

  final String id;
  final String kind;
  final String title;
  final String description;
  final String location;
  final DateTime? occurredAt;
  final String ownerId;
  final String posterName;
  final String? contactEmail;
  final String status;
  final DateTime? createdAt;
  final DateTime? expiresAt;

  factory LostFoundPost.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    DateTime? dateFrom(Object? value) =>
        value is Timestamp ? value.toDate() : null;

    return LostFoundPost(
      id: document.id,
      kind: data['kind'] as String? ?? 'lost',
      title: data['title'] as String? ?? 'Eşya ilanı',
      description: data['description'] as String? ?? '',
      location: data['location'] as String? ?? '',
      occurredAt: dateFrom(data['occurredAt']),
      ownerId: data['ownerId'] as String? ?? '',
      posterName: data['posterName'] as String? ?? 'Öğrenci',
      contactEmail: data['contactEmail'] as String?,
      status: data['status'] as String? ?? 'active',
      createdAt: dateFrom(data['createdAt']),
      expiresAt: dateFrom(data['expiresAt']),
    );
  }
}
