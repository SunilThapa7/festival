class Wish {
  final String id;
  final String festivalId;
  final String language; // 'ne' | 'en'
  final String title;
  final String message;
  final DateTime createdAt;

  Wish({
    required this.id,
    required this.festivalId,
    required this.language,
    required this.title,
    required this.message,
    required this.createdAt,
  });

  factory Wish.fromMap(Map<String, dynamic> m) => Wish(
        id: m['id'] as String,
        festivalId: (m['festival_id'] ?? '') as String,
        language: (m['language'] ?? 'ne') as String,
        title: (m['title'] ?? '') as String,
        message: (m['message'] ?? '') as String,
        createdAt: DateTime.tryParse((m['created_at'] ?? DateTime.now().toIso8601String()).toString()) ?? DateTime.now(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'festival_id': festivalId,
        'language': language,
        'title': title,
        'message': message,
        'created_at': createdAt.toIso8601String(),
      };
}
