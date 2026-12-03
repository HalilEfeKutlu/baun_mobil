class StudentClass {
  const StudentClass({
    required this.id,
    required this.name,
    required this.weekday,
    required this.startMinute,
    required this.endMinute,
    this.location = '',
    this.instructor = '',
  });

  final String id;
  final String name;
  final int weekday;
  final int startMinute;
  final int endMinute;
  final String location;
  final String instructor;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'weekday': weekday,
    'startMinute': startMinute,
    'endMinute': endMinute,
    'location': location,
    'instructor': instructor,
  };

  factory StudentClass.fromJson(Map<String, dynamic> json) => StudentClass(
    id: json['id'] as String,
    name: json['name'] as String,
    weekday: json['weekday'] as int,
    startMinute: json['startMinute'] as int,
    endMinute: json['endMinute'] as int,
    location: json['location'] as String? ?? '',
    instructor: json['instructor'] as String? ?? '',
  );

  static bool overlaps(
    StudentClass left,
    StudentClass right, {
    String? ignoreId,
  }) =>
      left.weekday == right.weekday &&
      right.id != ignoreId &&
      left.startMinute < right.endMinute &&
      left.endMinute > right.startMinute;

  static String formatMinute(int minute) =>
      '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';
}
