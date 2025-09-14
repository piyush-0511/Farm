// lib/services/user_cache.dart
import 'package:supabase_flutter/supabase_flutter.dart';

class UserCache {
  static final Map<String, String> _cache = {};

  static Future<String> getName(String userId) async {
    if (_cache.containsKey(userId)) return _cache[userId]!;

    final supabase = Supabase.instance.client;
    final res = await supabase
        .from('users')
        .select('name')
        .eq('id', userId)
        .maybeSingle();

    final name = res != null ? res['name'] as String : 'Unknown';
    _cache[userId] = name;
    return name;
  }
}
