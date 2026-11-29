class Announcement {
  const Announcement({
    required this.title,
    required this.publishedAt,
    required this.url,
  });

  final String title;
  final DateTime publishedAt;
  final Uri url;
}
