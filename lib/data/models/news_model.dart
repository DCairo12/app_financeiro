class NewsArticle {
  final String title;
  final String description;
  final String url;
  final String? imageUrl;
  final String source;
  final DateTime publishedAt;

  const NewsArticle({
    required this.title, required this.description, required this.url,
    this.imageUrl, required this.source, required this.publishedAt,
  });

  factory NewsArticle.fromJson(Map<String, dynamic> json) => NewsArticle(
    title: json['title'] as String? ?? 'Sem titulo',
    description: json['description'] as String? ?? '',
    url: json['url'] as String? ?? '',
    imageUrl: json['image'] as String?,
    source: (json['source'] as Map<String, dynamic>?)?['name'] as String? ?? 'Desconhecido',
    publishedAt: DateTime.tryParse(json['publishedAt'] as String? ?? '') ?? DateTime.now(),
  );
}
