import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// 측정. friend_events에 쓰기만 한다(읽기는 막혀 있음). 개인정보는 넣지 않는다.
/// 웹은 랜딩이 넘긴 ?vid=&ref=를 이어 써서 랜딩 → 앱 깔때기를 한 사람 단위로 잇는다.
class Track {
  Track._();
  static String _vid = '';
  static String? _ref;

  static Future<void> init() async {
    String? vid;
    try {
      final q = Uri.base.queryParameters;
      if (kIsWeb) {
        vid = q['vid'];
        _ref = (q['ref'] ?? q['utm_source'] ?? q['ad'])?.toLowerCase();
      }
      final prefs = await SharedPreferences.getInstance();
      if (vid != null && RegExp(r'^[A-Za-z0-9]{8,64}$').hasMatch(vid)) {
        await prefs.setString('ff_vid', vid);
      } else {
        vid = prefs.getString('ff_vid');
      }
      if (vid == null) {
        final r = Random.secure();
        vid = List.generate(32, (_) => '0123456789abcdef'[r.nextInt(16)]).join();
        await prefs.setString('ff_vid', vid);
      }
      if (_ref != null) {
        await prefs.setString('ff_ref', _ref!);
      } else {
        _ref = prefs.getString('ff_ref');
      }
    } catch (_) {
      vid ??= DateTime.now().microsecondsSinceEpoch.toString().padLeft(16, '0');
    }
    _vid = vid;
  }

  static void event(String name, [Map<String, dynamic> props = const {}]) {
    if (_vid.isEmpty) return;
    final db = Supabase.instance.client;
    db.from('friend_events').insert({
      'vid': _vid,
      'user_id': db.auth.currentUser?.id,
      'source': kIsWeb ? 'web' : (defaultTargetPlatform == TargetPlatform.android ? 'android' : 'ios'),
      'event': name,
      'props': props,
      'ref': _ref == null ? null : (_ref!.length > 80 ? _ref!.substring(0, 80) : _ref),
    }).catchError((_) => null);
  }
}
