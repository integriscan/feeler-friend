import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// 블루미형 화면에 필요한 이용자 상태. Supabase에 저장하고 여기에는 화면용 사본만 둔다.
///   코인·내역·출석체크  → friend_wallets / friend_coin_ledger / friend_checkins (쓰기는 서버 함수로만)
///   팔로우·피드 반응    → friend_follows / friend_post_reacts
///   내 프로필 칩·ID·사진 → friend_users(handle, mbti, interests, avatar_path) + 저장소 friend-avatars
///   친구별 설정         → friend_friends(gender, model, guideline, voice, is_public, oneliner, pattern, strip_off)
/// 이 기기에만 두는 것: 화면 모드, 채팅 글자 크기(기기 설정이라서).
class Local {
  Local._();
  static late SharedPreferences _p;
  static final changed = ValueNotifier<int>(0);
  static SupabaseClient get _db => Supabase.instance.client;
  static String? get _uid => _db.auth.currentUser?.id;

  static Future<void> init() async => _p = await SharedPreferences.getInstance();
  static void _bump() => changed.value++;

  /// 서버에서 한 번에 불러온다. 실패해도 앱은 기본값으로 계속 움직인다.
  static Future<void> sync() async {
    if (_uid == null) return;
    await Future.wait([
      _syncWallet(),
      _safe(() async => _follows = {for (final r in await _db.from('friend_follows').select('target')) r['target'] as String}),
      _safe(() async => _reacted = {for (final r in await _db.from('friend_post_reacts').select('target')) r['target'] as String}),
      _safe(() async {
        final me = await _db.from('friend_users').select('handle, mbti, interests, avatar_path').eq('id', _uid!).maybeSingle();
        _handle = (me?['handle'] as String?) ?? '';
        _mbti = (me?['mbti'] as String?) ?? '';
        _myInterests = List<String>.from(me?['interests'] ?? const []);
        final path = me?['avatar_path'] as String?;
        if (path == null) {
          avatar = null;
        } else {
          avatar ??= await _db.storage.from(_bucket).download(path);
        }
      }),
    ]);
    _bump();
  }

  static Future<void> _safe(Future<void> Function() f) async {
    try {
      await f();
    } catch (e) {
      debugPrint('Local.sync: $e');
    }
  }

  // ---- 코인 ----
  static int _coins = 100;
  static List<Map<String, dynamic>> _ledger = [];
  static List<String> _checkins = [];
  static int get coins => _coins;
  static List<Map<String, dynamic>> get ledger => _ledger;

  static Future<void> _syncWallet() => _safe(() async {
        _coins = (await _db.rpc('friend_wallet')) as int;
        final l = await _db.from('friend_coin_ledger').select('delta, reason, created_at').order('created_at', ascending: false).limit(100);
        _ledger = [for (final r in l) {'n': r['delta'], 'why': r['reason'], 'at': r['created_at']}];
        final c = await _db.from('friend_checkins').select('day').order('day', ascending: false).limit(31);
        _checkins = [for (final r in c) r['day'] as String];
      });

  /// 모자라면 false
  static Future<bool> spend(int n, String why) async {
    try {
      _coins = (await _db.rpc('friend_spend', params: {'n': n, 'why': why})) as int;
      await _syncWallet();
      _bump();
      return true;
    } on PostgrestException catch (e) {
      if (e.message.contains('not_enough')) return false;
      // 서버 함수가 없거나 잠깐 실패해도 대화는 막지 않는다.
      debugPrint('spend: ${e.message}');
      return true;
    } catch (e) {
      debugPrint('spend: $e');
      return true;
    }
  }

  // ---- 출석체크 (날짜는 한국 시간) ----
  static String _day(DateTime d) {
    final k = d.toUtc().add(const Duration(hours: 9));
    return '${k.year}-${k.month.toString().padLeft(2, '0')}-${k.day.toString().padLeft(2, '0')}';
  }

  static bool get checkedToday => _checkins.contains(_day(DateTime.now()));
  static int get streak {
    final set = _checkins.toSet();
    var d = DateTime.now();
    if (!set.contains(_day(d))) d = d.subtract(const Duration(days: 1));
    var n = 0;
    while (set.contains(_day(d))) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }

  static int rewardFor(int dayInWeek) => dayInWeek == 7 ? 50 : 10;

  static Future<int> checkIn() async {
    final r = Map<String, dynamic>.from(await _db.rpc('friend_checkin') as Map);
    _coins = r['coins'] as int;
    await _syncWallet();
    _bump();
    return r['reward'] as int;
  }

  // ---- 팔로우 ----
  static Set<String> _follows = {};
  static Set<String> get follows => _follows;
  static Future<void> toggleFollow(String id) async {
    final on = !_follows.contains(id);
    on ? _follows.add(id) : _follows.remove(id);
    _bump();
    try {
      on
          ? await _db.from('friend_follows').insert({'user_id': _uid, 'target': id})
          : await _db.from('friend_follows').delete().eq('target', id);
    } catch (e) {
      on ? _follows.remove(id) : _follows.add(id);
      _bump();
      rethrow;
    }
  }

  // ---- 내 프로필 ----
  static String _handle = '', _mbti = '';
  static List<String> _myInterests = [];
  static String get handle => _handle;
  static String get mbti => _mbti;
  static List<String> get myInterests => _myInterests;

  /// 이미 다른 사람이 쓰는 ID면 'taken'을 던진다.
  static Future<void> setHandle(String v) async {
    try {
      await _db.from('friend_users').update({'handle': v}).eq('id', _uid!);
    } on PostgrestException catch (e) {
      if (e.code == '23505') throw 'taken';
      rethrow;
    }
    _handle = v;
    _bump();
  }

  static Future<void> setMbti(String v) async {
    await _db.from('friend_users').update({'mbti': v.isEmpty ? null : v}).eq('id', _uid!);
    _mbti = v;
    _bump();
  }

  static Future<void> setMyInterests(List<String> v) async {
    await _db.from('friend_users').update({'interests': v}).eq('id', _uid!);
    _myInterests = v;
    _bump();
  }

  // ---- 내 프로필 사진 (비공개 버킷, 본인만 읽고 쓴다) ----
  static const _bucket = 'friend-avatars';
  static Uint8List? avatar;

  static Future<void> setAvatar(Uint8List bytes, {String contentType = 'image/jpeg'}) async {
    final path = '$_uid/avatar';
    await _db.storage.from(_bucket).uploadBinary(path, bytes, fileOptions: FileOptions(upsert: true, contentType: contentType));
    await _db.from('friend_users').update({'avatar_path': path}).eq('id', _uid!);
    avatar = bytes;
    _bump();
  }

  static Future<void> removeAvatar() async {
    try {
      await _db.storage.from(_bucket).remove(['$_uid/avatar']);
    } catch (e) {
      debugPrint('removeAvatar: $e');
    }
    await _db.from('friend_users').update({'avatar_path': null}).eq('id', _uid!);
    avatar = null;
    _bump();
  }

  // ---- 설정 (이 기기에만) ----
  static bool get dark => _p.getBool('ff_dark') ?? false;
  static Future<void> setDark(bool v) async {
    await _p.setBool('ff_dark', v);
    _bump();
  }

  /// 채팅 글자 크기 0~4, 기본 2
  static int get fontStep => _p.getInt('ff_font') ?? 2;
  static double get chatFont => const [13.0, 14.0, 15.0, 17.0, 19.0][fontStep];
  static Future<void> setFontStep(int v) async {
    await _p.setInt('ff_font', v);
    _bump();
  }

  // ---- 친구별 설정 (friend_friends 열) ----
  static const _col = {
    'gender': 'gender',
    'model': 'model',
    'guideline': 'guideline',
    'voice': 'voice',
    'public': 'is_public',
    'oneliner': 'oneliner',
    'pattern': 'pattern',
    'strip_off': 'strip_off',
  };
  static final Map<String, Map<String, dynamic>> _extras = {};

  /// Repo.friends()가 불러온 행으로 채운다.
  static void cacheFriendRows(List<Map<String, dynamic>> rows) {
    for (final r in rows) {
      _extras[r['id'] as String] = {
        for (final e in _col.entries)
          if (r[e.value] != null) e.key: r[e.value],
      };
    }
  }

  static Map<String, dynamic> extras(String friendId) => Map<String, dynamic>.from(_extras[friendId] ?? const {});
  static Future<void> setExtra(String friendId, String key, Object? value) async {
    (_extras[friendId] ??= {})[key] = value;
    _bump();
    try {
      await _db.from('friend_friends').update({_col[key]!: value}).eq('id', friendId);
    } catch (e) {
      debugPrint('setExtra $key: $e');
    }
  }

  /// 서버가 이미 바꾼 값을 화면용 사본에만 반영한다(친구 공개처럼 서버 함수가 쓰는 값).
  static void setExtraCached(String friendId, String key, Object? value) {
    (_extras[friendId] ??= {})[key] = value;
    _bump();
  }

  static String model(String friendId) => extras(friendId)['model'] ?? 'Plus';
  static int modelCost(String m) => m == 'Ultra' ? 20 : (m == 'Plus' ? 10 : 0);

  // ---- 피드 반응(내가 누른 것) ----
  static Set<String> _reacted = {};
  static Set<String> get reacted => _reacted;
  static Future<void> toggleReact(String key) async {
    final on = !_reacted.contains(key);
    on ? _reacted.add(key) : _reacted.remove(key);
    _bump();
    try {
      on
          ? await _db.from('friend_post_reacts').insert({'user_id': _uid, 'target': key})
          : await _db.from('friend_post_reacts').delete().eq('target', key);
    } catch (e) {
      debugPrint('toggleReact: $e');
    }
  }

  /// 로그아웃·계정 삭제 뒤 화면용 사본을 비운다.
  static Future<void> clearAll() async {
    _coins = 100;
    _ledger = [];
    _checkins = [];
    _follows = {};
    _reacted = {};
    _handle = _mbti = '';
    _myInterests = [];
    avatar = null;
    _extras.clear();
    for (final k in _p.getKeys().where((k) => k.startsWith('ff_') && k != 'ff_vid' && k != 'ff_ref').toList()) {
      await _p.remove(k);
    }
    _bump();
  }
}
