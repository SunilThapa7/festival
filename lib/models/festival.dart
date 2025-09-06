class Festival {
  final String id;
  final String name;
  final String description;
  final String heroImageUrl;
  final String category; // religious | national | cultural | seasonal
  final DateTime? startDate;
  final bool isActive;
  final int sortOrder;

  Festival({
    required this.id,
    required this.name,
    required this.description,
    required this.heroImageUrl,
    required this.category,
    required this.startDate,
    required this.isActive,
    required this.sortOrder,
  });

  factory Festival.fromMap(Map<String, dynamic> m) => Festival(
        id: m['id'] as String,
        name: (m['name'] ?? '') as String,
        description: (m['description'] ?? '') as String,
        heroImageUrl: (m['hero_image_url'] ?? '') as String,
        category: (m['category'] ?? '') as String,
        startDate: m['start_date'] != null ? DateTime.tryParse(m['start_date'].toString()) : null,
        isActive: (m['is_active'] ?? true) as bool,
        sortOrder: (m['sort_order'] ?? 0) as int,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'description': description,
        'hero_image_url': heroImageUrl,
        'category': category,
        'start_date': startDate?.toIso8601String(),
        'is_active': isActive,
        'sort_order': sortOrder,
      };
}
