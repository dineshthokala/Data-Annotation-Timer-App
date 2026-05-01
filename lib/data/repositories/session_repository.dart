// Session repository — orchestrates local SQLite + remote Supabase
// Implements offline-first: writes always go to local first, then sync to remote

import 'package:connectivity_plus/connectivity_plus.dart';
import '../local/session_database.dart';
import '../remote/supabase_service.dart';
import '../models/session.dart';

class SessionRepository {
  final SessionDatabase _localDb = SessionDatabase.instance;
  final SupabaseService _remote = SupabaseService();
  final Connectivity _connectivity = Connectivity();

  Future<bool> get _isOnline async {
    final result = await _connectivity.checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }

  // ---- Sessions ----

  /// Create a session — saves locally first, then tries to sync
  Future<void> createSession(Session session) async {
    final localId = await _localDb.create(session);

    // Try immediate sync
    if (await _isOnline && _remote.isAuthenticated) {
      final supabaseId = await _remote.upsertSession(session);
      if (supabaseId != null) {
        await _localDb.markSynced(localId, supabaseId);
      }
    }
  }

  /// Get all sessions from local DB (source of truth)
  Future<List<Session>> getAllSessions() async {
    return await _localDb.readAllSessions();
  }

  /// Update a session (note, category, etc.)
  Future<void> updateSession(Session session) async {
    await _localDb.updateSession(session.copyWith(synced: false));

    if (await _isOnline &&
        _remote.isAuthenticated &&
        session.supabaseId != null) {
      await _remote.upsertSession(session);
      if (session.id != null) {
        await _localDb.markSynced(session.id!, session.supabaseId!);
      }
    }
  }

  /// Delete a session from local and remote
  Future<void> deleteSession(Session session) async {
    if (session.id != null) {
      await _localDb.deleteSession(session.id!);
    }
    if (session.supabaseId != null && await _isOnline) {
      await _remote.deleteSession(session.supabaseId!);
    }
  }

  /// Delete all local sessions
  Future<void> deleteAllSessions() async {
    await _localDb.deleteAll();
  }

  /// Sync all unsynced local sessions to Supabase
  Future<int> syncPendingSessions() async {
    if (!await _isOnline || !_remote.isAuthenticated) return 0;

    final unsyncedSessions = await _localDb.readUnsyncedSessions();
    int synced = 0;

    for (final session in unsyncedSessions) {
      final supabaseId = await _remote.upsertSession(session);
      if (supabaseId != null && session.id != null) {
        await _localDb.markSynced(session.id!, supabaseId);
        synced++;
      }
    }

    return synced;
  }

  /// Pull remote sessions that don't exist locally (for multi-device)
  Future<int> pullRemoteSessions() async {
    if (!await _isOnline || !_remote.isAuthenticated) return 0;

    final remoteSessions = await _remote.fetchAllSessions();
    final localSessions = await _localDb.readAllSessions();

    // Find remote sessions not in local DB (by supabase_id)
    final localSupabaseIds = localSessions
        .where((s) => s.supabaseId != null)
        .map((s) => s.supabaseId!)
        .toSet();

    int pulled = 0;
    for (final remote in remoteSessions) {
      if (remote.supabaseId != null &&
          !localSupabaseIds.contains(remote.supabaseId)) {
        await _localDb.create(remote.copyWith(synced: true));
        pulled++;
      }
    }

    return pulled;
  }

  /// Full sync: push pending + pull remote
  Future<({int pushed, int pulled})> fullSync() async {
    final pushed = await syncPendingSessions();
    final pulled = await pullRemoteSessions();
    return (pushed: pushed, pulled: pulled);
  }
}
