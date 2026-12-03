import 'package:cloud_firestore/cloud_firestore.dart';

class CampusEvent {
  const CampusEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.location,
    required this.startsAt,
  });

  final String id;
  final String title;
  final String description;
  final String location;
  final DateTime startsAt;

  factory CampusEvent.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    final startsAt = data['startsAt'];
    return CampusEvent(
      id: document.id,
      title: data['title'] as String? ?? 'Etkinlik',
      description: data['description'] as String? ?? '',
      location: data['location'] as String? ?? '',
      startsAt: startsAt is Timestamp ? startsAt.toDate() : DateTime.now(),
    );
  }
}

String formatCampusDateTime(DateTime dateTime) =>
    '${dateTime.day.toString().padLeft(2, '0')}.${dateTime.month.toString().padLeft(2, '0')}.${dateTime.year}  '
    '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
