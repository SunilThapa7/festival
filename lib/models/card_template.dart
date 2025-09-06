class CardTemplate {
  final String id;
  final String festivalId;
  final String backgroundUrl;
  final bool isPublished;
  final DateTime createdAt;

  CardTemplate({
    required this.id,
    required this.festivalId,
    required this.backgroundUrl,
    required this.isPublished,
    required this.createdAt,
  });

  factory CardTemplate.fromMap(Map<String, dynamic> m) => CardTemplate(
        id: m['id'] as String,
        festivalId: (m['festival_id'] ?? '') as String,
        backgroundUrl: (m['background_url'] ?? '') as String,
        isPublished: (m['is_published'] ?? false) as bool,
        createdAt: DateTime.tryParse((m['created_at'] ?? DateTime.now().toIso8601String()).toString()) ?? DateTime.now(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'festival_id': festivalId,
        'background_url': backgroundUrl,
        'is_published': isPublished,
        'created_at': createdAt.toIso8601String(),
      };
}
