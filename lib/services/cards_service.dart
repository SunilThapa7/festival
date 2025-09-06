import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:admin/models/card_template.dart';
import 'package:admin/services/upload_service.dart';

class CardsService {
  CardsService._();
  static final CardsService _instance = CardsService._();
  factory CardsService() => _instance;

  final SupabaseClient _client = Supabase.instance.client;

  Future<List<CardTemplate>> fetchCards({String? festivalId}) async {
    dynamic res;
    if (festivalId != null && festivalId.isNotEmpty) {
      res = await _client
          .from('cards')
          .select()
          .eq('festival_id', festivalId)
          .order('created_at', ascending: false);
    } else {
      res = await _client.from('cards').select().order('created_at', ascending: false);
    }
    final list = List<Map<String, dynamic>>.from(res as List);
    return list.map(CardTemplate.fromMap).toList();
  }

  Future<CardTemplate> createCard({
    required String festivalId,
    Uint8List? backgroundBytes,
    String? fileName,
    String? backgroundUrl,
    bool isPublished = false,
  }) async {
    String url = backgroundUrl ?? '';
    if (backgroundBytes != null && fileName != null) {
      url = await UploadService().uploadBytes(bytes: backgroundBytes, fileName: fileName, folder: 'cards');
    }
    final insert = {
      'festival_id': festivalId,
      'background_url': url,
      'is_published': isPublished,
    };
    final res = await _client.from('cards').insert(insert).select().single();
    return CardTemplate.fromMap(Map<String, dynamic>.from(res as Map));
  }

  Future<CardTemplate> updateCard(CardTemplate data) async {
    final update = {
      'festival_id': data.festivalId,
      'background_url': data.backgroundUrl,
      'is_published': data.isPublished,
    };
    final res = await _client
        .from('cards')
        .update(update)
        .eq('id', data.id)
        .select()
        .single();
    return CardTemplate.fromMap(Map<String, dynamic>.from(res as Map));
  }

  Future<void> deleteCard(String id) async {
    await _client.from('cards').delete().eq('id', id);
  }
}
