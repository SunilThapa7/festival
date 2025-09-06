import 'package:supabase_flutter/supabase_flutter.dart';

class UserService {
  UserService._();
  static final UserService _instance = UserService._();
  factory UserService() => _instance;

  final _client = Supabase.instance.client;

  Future<void> upsertProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    final email = user.email;
    await _client.from('profiles').upsert({
      'id': user.id,
      'email': email,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> recordLoginEvent({String via = 'admin_app'}) async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    await _client.from('admin_login_events').insert({
      'user_id': user.id,
      'email': user.email,
      'via': via,
      'logged_at': DateTime.now().toIso8601String(),
      'session_id': _client.auth.currentSession?.accessToken,
    });
  }

  Future<Map<String, dynamic>?> getMyProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    final res = await _client.from('profiles').select().eq('id', user.id).maybeSingle();
    return res == null ? null : Map<String, dynamic>.from(res as Map);
  }

  Future<void> updateMyProfile({String? displayName, String? avatarUrl}) async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    final update = <String, dynamic>{
      if (displayName != null) 'display_name': displayName,
      if (avatarUrl != null) 'avatar_url': avatarUrl,
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (update.isEmpty) return;
    await _client.from('profiles').update(update).eq('id', user.id);
  }

  Future<List<Map<String, dynamic>>> fetchMyLoginEvents({int limit = 20}) async {
    final user = _client.auth.currentUser;
    if (user == null) return [];
    final res = await _client
        .from('admin_login_events')
        .select()
        .eq('user_id', user.id)
        .order('logged_at', ascending: false)
        .limit(limit);
    return List<Map<String, dynamic>>.from(res as List);
  }
}
