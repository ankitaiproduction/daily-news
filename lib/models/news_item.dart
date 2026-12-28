class NewsItem {
  final String title;
  final String link;
  final String source;
  final String summary;
  final DateTime? publishedAt;

  const NewsItem({
    required this.title,
    required this.link,
    required this.source,
    this.summary = '',
    this.publishedAt,
  });
}
