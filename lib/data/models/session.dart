// Session model — local SQLite + Supabase compatible

class Session {
  final int? id; // Local SQLite ID
  final String? supabaseId; // Remote Supabase UUID
  final DateTime startTime;
  final int totalSeconds;
  final int intervalSeconds;
  final String? note;
  final String? category;
  final bool synced; // Whether this session has been pushed to Supabase

  Session({
    this.id,
    this.supabaseId,
    required this.startTime,
    required this.totalSeconds,
    this.intervalSeconds = 0,
    this.note,
    this.category,
    this.synced = false,
  });

  DateTime get endTime => startTime.add(Duration(seconds: totalSeconds));

  Session copyWith({
    int? id,
    String? supabaseId,
    DateTime? startTime,
    int? totalSeconds,
    int? intervalSeconds,
    String? note,
    String? category,
    bool? synced,
  }) {
    return Session(
      id: id ?? this.id,
      supabaseId: supabaseId ?? this.supabaseId,
      startTime: startTime ?? this.startTime,
      totalSeconds: totalSeconds ?? this.totalSeconds,
      intervalSeconds: intervalSeconds ?? this.intervalSeconds,
      note: note ?? this.note,
      category: category ?? this.category,
      synced: synced ?? this.synced,
    );
  }

  // --- SQLite ---
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'supabase_id': supabaseId,
      'start_time': startTime.toIso8601String(),
      'total_seconds': totalSeconds,
      'interval_seconds': intervalSeconds,
      'note': note,
      'category': category,
      'synced': synced ? 1 : 0,
    };
  }

  factory Session.fromMap(Map<String, dynamic> map) {
    return Session(
      id: map['id'],
      supabaseId: map['supabase_id'],
      startTime: DateTime.parse(map['start_time']),
      totalSeconds: map['total_seconds'],
      intervalSeconds: map['interval_seconds'] ?? 0,
      note: map['note'],
      category: map['category'],
      synced: (map['synced'] ?? 0) == 1,
    );
  }

  // --- Supabase ---
  Map<String, dynamic> toSupabase(String userId) {
    return {
      if (supabaseId != null) 'id': supabaseId,
      'user_id': userId,
      'start_time': startTime.toIso8601String(),
      'total_seconds': totalSeconds,
      'interval_seconds': intervalSeconds,
      'note': note,
      'category': category,
    };
  }

  factory Session.fromSupabase(Map<String, dynamic> map) {
    return Session(
      supabaseId: map['id'],
      startTime: DateTime.parse(map['start_time']),
      totalSeconds: map['total_seconds'],
      intervalSeconds: map['interval_seconds'] ?? 0,
      note: map['note'],
      category: map['category'],
      synced: true,
    );
  }
}
