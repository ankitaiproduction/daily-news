import 'package:supabase_flutter/supabase_flutter.dart';

/// Sign-in + profile. The app signs in anonymously (no email, no password
/// screen) so nothing on the phone shows who is using it.
class SessionService {
  static SupabaseClient get _c => Supabase.instance.client;

  static Future<String> ensureUser() async {
    final existing = _c.auth.currentUser;
    if (existing != null) {
      await _ensureProfile(existing.id);
      return existing.id;
    }

    final res = await _c.auth.signInAnonymously();
    final uid = res.user?.id;
    if (uid == null) {
      throw Exception(
        'Could not create a session. Is Anonymous sign-in enabled in Supabase?',
      );
    }
    await _ensureProfile(uid);
    return uid;
  }

  static Future<void> _ensureProfile(String uid) async {
    final row = await _c
        .from('profiles')
        .select('id')
        .eq('id', uid)
        .maybeSingle();
    if (row == null) {
      await _c.from('profiles').insert({'id': uid});
    }
  }

  static Future<String> myName(String uid) async {
    final row = await _c
        .from('profiles')
        .select('display_name')
        .eq('id', uid)
        .maybeSingle();
    final name = (row?['display_name'] ?? '').toString().trim();
    return name.isEmpty ? 'Partner' : name;
  }

  static Future<void> setName(String uid, String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    await _c.from('profiles').update({'display_name': clean}).eq('id', uid);
  }
}
