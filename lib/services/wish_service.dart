import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:admin/models/wish.dart';

class WishService {
  WishService._();
  static final WishService _instance = WishService._();
  factory WishService() => _instance;

  final SupabaseClient _client = Supabase.instance.client;

  Future<List<Wish>> fetchWishes({String? festivalId}) async {
    dynamic res;
    if (festivalId != null && festivalId.isNotEmpty) {
      res = await _client
          .from('wishes')
          .select()
          .eq('festival_id', festivalId)
          .order('created_at', ascending: false);
    } else {
      res = await _client
          .from('wishes')
          .select()
          .order('created_at', ascending: false);
    }
    final list = List<Map<String, dynamic>>.from(res as List);
    return list.map(Wish.fromMap).toList();
  }

  Future<Wish> createWish(Wish data) async {
    final insert = {
      'festival_id': data.festivalId,
      'language': data.language,
      'title': data.title,
      'message': data.message,
    };
    final res = await _client.from('wishes').insert(insert).select().single();
    return Wish.fromMap(Map<String, dynamic>.from(res as Map));
  }

  Future<Wish> updateWish(Wish data) async {
    final update = {
      'festival_id': data.festivalId,
      'language': data.language,
      'title': data.title,
      'message': data.message,
    };
    final res = await _client
        .from('wishes')
        .update(update)
        .eq('id', data.id)
        .select()
        .single();
    return Wish.fromMap(Map<String, dynamic>.from(res as Map));
  }

  Future<void> deleteWish(String id) async {
    await _client.from('wishes').delete().eq('id', id);
  }
}
