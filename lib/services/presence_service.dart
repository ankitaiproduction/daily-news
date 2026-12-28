import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Writes my "last seen" heartbeat while the app is open.
/// The partner's chat header reads it to show online / last seen.
class PresenceService {
  Timer? _timer;
  bool _running = false;

  void start() {
    if (_running) return;
    _running = true;
    _touch();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => _touch());
  }

  void stop({bool touch = false}) {
    _timer?.cancel();
    _timer = null;
    _running = false;
    if (touch) _touch();
  }

  Future<void> _touch() async {
    final client = Supabase.instance.client;
    final uid = client.auth.currentUser?.id;
    if (uid == null) return;
    try {
      await client
          .from('profiles')
          .update({'last_seen_at': DateTime.now().toUtc().toIso8601String()})
          .eq('id', uid);
    } catch (_) {
      // Offline right now - the next heartbeat will try again.
    }
  }
}
