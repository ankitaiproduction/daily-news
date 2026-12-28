import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The 4-digit PIN that hides the chat.
///
/// Only a SHA-256 hash is stored - never the PIN itself. The hash is saved in
/// the user's own profile row (so it survives a reinstall and works on both
/// phones) and cached on the device for instant checks.
class PinService {
  static String _key(String uid) => 'daily_news_pin_hash_$uid';

  static String hash(String uid, String pin) =>
      sha256.convert(utf8.encode('daily-news::$uid::$pin')).toString();

  static Future<String?> loadHash(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_key(uid));
    if (cached != null) return cached;

    final row = await Supabase.instance.client
        .from('profiles')
        .select('pin_hash')
        .eq('id', uid)
        .maybeSingle();
    final server = row?['pin_hash'] as String?;
    if (server != null) {
      await prefs.setString(_key(uid), server);
    }
    return server;
  }

  static Future<bool> hasPin(String uid) async => (await loadHash(uid)) != null;

  static Future<void> savePin(String uid, String pin) async {
    final h = hash(uid, pin);
    await Supabase.instance.client
        .from('profiles')
        .update({'pin_hash': h})
        .eq('id', uid);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(uid), h);
  }

  static Future<bool> verify(String uid, String pin) async {
    final h = await loadHash(uid);
    return h != null && h == hash(uid, pin);
  }
}
