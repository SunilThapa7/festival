import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:admin/models/festival.dart';

class FestivalService {
  FestivalService._();
  static final FestivalService _instance = FestivalService._();
  factory FestivalService() => _instance;

  final SupabaseClient _client = Supabase.instance.client;

  Future<List<Festival>> fetchFestivals() async {
    final res = await _client
        .from('festivals')
        .select()
        .order('sort_order', ascending: true);
    final list = List<Map<String, dynamic>>.from(res as List);
    return list.map(Festival.fromMap).toList();
  }

  Future<Festival> createFestival(Festival data) async {
    final insert = {
      'name': data.name,
      'description': data.description,
      'hero_image_url': data.heroImageUrl,
      'category': data.category,
      'start_date': data.startDate?.toIso8601String(),
      'is_active': data.isActive,
      'sort_order': data.sortOrder,
    };
    final res = await _client.from('festivals').insert(insert).select().single();
    return Festival.fromMap(Map<String, dynamic>.from(res as Map));
  }

  Future<Festival> updateFestival(Festival data) async {
    final update = {
      'name': data.name,
      'description': data.description,
      'hero_image_url': data.heroImageUrl,
      'category': data.category,
      'start_date': data.startDate?.toIso8601String(),
      'is_active': data.isActive,
      'sort_order': data.sortOrder,
    };
    final res = await _client
        .from('festivals')
        .update(update)
        .eq('id', data.id)
        .select()
        .single();
    return Festival.fromMap(Map<String, dynamic>.from(res as Map));
  }

  Future<void> deleteFestival(String id) async {
    await _client.from('festivals').delete().eq('id', id);
  }
}
