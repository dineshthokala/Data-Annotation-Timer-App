// Supabase remote service — handles all Supabase CRUD operations

import 'package:supabase_flutter/supabase_flutter.dart' hide Session;
import '../models/session.dart';
import '../models/user_settings.dart';

class SupabaseService {
  final SupabaseClient _client = Supabase.instance.client;

  String? get currentUserId => _client.auth.currentUser?.id;

  bool get isAuthenticated => _client.auth.currentUser != null;

  // ---- Auth ----

  Future<AuthResponse> signUp(String email, String password) async {
    return await _client.auth.signUp(email: email, password: password);
  }

  Future<AuthResponse> signIn(String email, String password) async {
    return await _client.auth
        .signInWithPassword(email: email, password: password);
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  // ---- Sessions ----

  Future<String?> upsertSession(Session session) async {
    final userId = currentUserId;
    if (userId == null) return null;

    try {
      final data = session.toSupabase(userId);
      final response =
          await _client.from('sessions').upsert(data).select('id').single();
      return response['id'] as String;
    } catch (e) {
      return null;
    }
  }

  Future<List<Session>> fetchAllSessions() async {
    final userId = currentUserId;
    if (userId == null) return [];

    try {
      final response = await _client
          .from('sessions')
          .select()
          .eq('user_id', userId)
          .order('start_time', ascending: false);

      return (response as List)
          .map((map) => Session.fromSupabase(map))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<bool> deleteSession(String supabaseId) async {
    try {
      await _client.from('sessions').delete().eq('id', supabaseId);
      return true;
    } catch (e) {
      return false;
    }
  }

  // ---- User Settings ----

  Future<void> saveSettings(UserSettings settings) async {
    final userId = currentUserId;
    if (userId == null) return;

    try {
      await _client.from('user_settings').upsert(
            settings.toSupabase(userId),
            onConflict: 'user_id',
          );
    } catch (e) {
      // Silently fail — local settings are the fallback
    }
  }

  Future<UserSettings?> fetchSettings() async {
    final userId = currentUserId;
    if (userId == null) return null;

    try {
      final response = await _client
          .from('user_settings')
          .select()
          .eq('user_id', userId)
          .maybeSingle();

      if (response != null) {
        return UserSettings.fromSupabase(response);
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}
