import 'package:supabase_flutter/supabase_flutter.dart';

import 'local.dart';
import 'models.dart';
import 'public.dart';

/// Supabase 접근 전부. 화면은 이 클래스만 부른다.
class Repo {
  Repo._();
  static final Repo i = Repo._();
  SupabaseClient get _db => Supabase.instance.client;
  String get uid => _db.auth.currentUser!.id;

  Future<void> ensureSession() async {
    if (_db.auth.currentSession == null) await _db.auth.signInAnonymously();
  }

  // ---- 나 ----
  Future<Map<String, dynamic>?> me() async => await _db.from('friend_users').select().eq('id', uid).maybeSingle();
  Future<void> saveMe(String nickname) async =>
      _db.from('friend_users').upsert({'id': uid, 'nickname': nickname, 'age_ok': true});

  // ---- 친구 ----
  Future<List<Friend>> friends() async {
    final rows = await _db.from('friend_friends').select().eq('user_id', uid).order('created_at');
    Local.cacheFriendRows(rows);
    final list = rows.map<Friend>((r) => Friend.fromMap(r)).toList();
    list.sort((a, b) => (b.lastMessageAt ?? b.createdAt).compareTo(a.lastMessageAt ?? a.createdAt));
    return list;
  }

  Future<Friend> createFriend(Map<String, dynamic> data) async {
    final row = await _db.from('friend_friends').insert({...data, 'user_id': uid}).select().single();
    return Friend.fromMap(row);
  }

  Future<void> updateFriend(String id, Map<String, dynamic> data) => _db.from('friend_friends').update(data).eq('id', id);

  // ---- 공개 친구 (발견 탭, 친구끼리 대화) ----
  List<PublicFriend>? _discover;
  DateTime _discoverAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// Feeler가 만든 친구 + 다른 사람이 공개한 친구. 내 친구와 내가 신고한 친구는 서버가 뺀다.
  /// 홈과 발견 탭이 같이 쓰므로 1분 동안은 받아 둔 것을 돌려준다.
  Future<List<PublicFriend>> discover({bool force = false}) async {
    final cached = _discover;
    if (!force && cached != null && DateTime.now().difference(_discoverAt).inSeconds < 60) return cached;
    final rows = await _db.rpc('friend_discover') as List;
    final list = [for (final r in rows) PublicFriend.fromMap(Map<String, dynamic>.from(r as Map))];
    _discover = list;
    _discoverAt = DateTime.now();
    return list;
  }

  void forgetDiscover() => _discover = null;

  /// 내 친구를 발견 탭에 공개하거나 내린다. 공개는 서버의 공개 확인을 통과해야 한다.
  Future<PublishResult> publishFriend(String friendId, bool on) async {
    final r = await _ai({'action': 'publish_friend', 'friend_id': friendId, 'on': on});
    return PublishResult(r['public'] == true, (r['reason'] ?? '') as String);
  }

  /// 내 친구(friendId)와 공개된 친구(otherId)가 나누는 대화의 다음 몇 줄. 서버에 저장되지 않는다.
  Future<DuoResult> duo(String friendId, String otherId, List<DuoLine> history, {String? message}) async {
    final recent = history.length > 16 ? history.sublist(history.length - 16) : history;
    final r = await _ai({
      'action': 'duo',
      'friend_id': friendId,
      'other_id': otherId,
      'history': [for (final l in recent) l.toJson()],
      'message': ?message,
    });
    return DuoResult([
      for (final l in (r['lines'] as List? ?? const []))
        DuoLine((l['who'] ?? '') as String, (l['text'] ?? '') as String),
    ], r['remaining'] as int?);
  }

  /// 공개된 친구나 글을 신고한다. 신고한 것은 나에게 더 보이지 않는다.
  Future<void> report(String kind, String target, String reason) async {
    await _db.from('friend_reports').upsert({'user_id': uid, 'kind': kind, 'target': target, 'reason': reason}, onConflict: 'user_id,kind,target');
    if (kind == 'friend') forgetDiscover();
  }
  Future<void> deleteFriend(String id) => _db.from('friend_friends').delete().eq('id', id);

  // ---- 대화 ----
  Future<List<ChatMsg>> messages(String friendId) async {
    // order()의 기본값은 내림차순이다. 최근 300개를 가져와 시간 순서(옛것 → 새것)로 뒤집는다.
    final rows = await _db.from('friend_messages').select().eq('friend_id', friendId).order('created_at', ascending: false).order('id', ascending: false).limit(300);
    return rows.reversed.map<ChatMsg>((r) => ChatMsg.fromMap(r)).toList();
  }

  Future<void> sendPhoto(String friendId, String asset, String caption) async {
    await _db.from('friend_messages').insert({'friend_id': friendId, 'user_id': uid, 'role': 'photo', 'body': caption, 'photo': asset});
    await updateFriend(friendId, {'last_preview': '사진을 보냈어요', 'last_message_at': DateTime.now().toUtc().toIso8601String()});
  }

  static String localTime([DateTime? t]) {
    final d = t ?? DateTime.now();
    const w = ['월', '화', '수', '목', '금', '토', '일'];
    final h = d.hour;
    final ap = h < 12 ? '오전' : '오후';
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return '${d.year}년 ${d.month}월 ${d.day}일 (${w[d.weekday - 1]}) $ap $h12시 ${d.minute}분';
  }

  Future<Map<String, dynamic>> _ai(Map<String, dynamic> body) async {
    try {
      final res = await _db.functions.invoke('friend-ai', body: {...body, 'local_time': localTime()});
      return Map<String, dynamic>.from(res.data as Map);
    } on FunctionException catch (e) {
      final d = e.details is Map ? Map<String, dynamic>.from(e.details as Map) : <String, dynamic>{};
      if (e.status == 429 || e.status == 503) throw LimitReached(d['error'] ?? 'limit', d['message']);
      rethrow;
    }
  }

  Future<String?> greet(String friendId) async => (await _ai({'action': 'greet', 'friend_id': friendId}))['message'];

  Future<ChatResult> chat(String friendId, String text) async {
    final r = await _ai({'action': 'chat', 'friend_id': friendId, 'message': text});
    final mems = (r['memories'] as List? ?? []).map((m) => Memory(id: 0, category: m['category'], body: m['body'])).toList();
    return ChatResult(r['message'], mems, r['remaining']);
  }

  Future<List<String>> suggest(String friendId) async =>
      List<String>.from((await _ai({'action': 'suggest', 'friend_id': friendId}))['suggestions'] ?? const []);

  Future<int?> remainingToday() async {
    try {
      return (await _ai({'action': 'quota'}))['remaining'] as int?;
    } catch (_) {
      return null;
    }
  }

  // ---- 기억 노트 ----
  Future<List<Memory>> memories(String friendId) async {
    final rows = await _db.from('friend_memories').select().eq('friend_id', friendId).order('created_at');
    return rows.map<Memory>((r) => Memory.fromMap(r)).toList();
  }

  Future<void> addMemory(String friendId, String category, String body) =>
      _db.from('friend_memories').insert({'friend_id': friendId, 'user_id': uid, 'category': category, 'body': body});
  Future<void> updateMemory(int id, String body) =>
      _db.from('friend_memories').update({'body': body, 'updated_at': DateTime.now().toUtc().toIso8601String()}).eq('id', id);
  Future<void> deleteMemory(int id) => _db.from('friend_memories').delete().eq('id', id);

  // ---- 피드 ----
  Future<FeedQuestion?> todayQuestion() async {
    final q = (await _ai({'action': 'feed_question'}))['question'];
    return q == null ? null : FeedQuestion.fromMap(Map<String, dynamic>.from(q));
  }

  Future<List<FeedPost>> posts() async {
    final rows = await _db
        .from('friend_feed_posts')
        .select('id, body, created_at, question_id, friend_feed_questions(question, friend_id), friend_feed_reactions(friend_id, body, created_at), friend_feed_public(post_id)')
        .eq('user_id', uid)
        .order('created_at', ascending: false)
        .limit(50);
    // 공개한 내 글에는 다른 사람들이 누른 반응 수를 붙인다.
    final shared = [for (final r in rows) if (_has(r['friend_feed_public'])) r['id'] as int];
    final counts = <int, List<int>>{};
    if (shared.isNotEmpty) {
      try {
        final c = await _db.rpc('friend_feed_counts', params: {'post_ids': shared}) as List;
        for (final x in c) {
          counts[x['id'] as int] = fiveCounts(x['counts']);
        }
      } catch (_) {}
    }
    return rows.map<FeedPost>((r) {
      final q = r['friend_feed_questions'];
      final rx = (r['friend_feed_reactions'] as List? ?? []).map((x) => Reaction(x['friend_id'], x['body'])).toList();
      return FeedPost(
        id: r['id'],
        body: r['body'],
        question: q?['question'],
        askerId: q?['friend_id'],
        createdAt: DateTime.parse(r['created_at']).toLocal(),
        reactions: rx,
        isPublic: _has(r['friend_feed_public']),
        counts: counts[r['id']] ?? const [0, 0, 0, 0, 0],
      );
    }).toList();
  }

  static bool _has(Object? embedded) => embedded is Map || (embedded is List && embedded.isNotEmpty);

  /// 다른 사람들이 공개한 속마음. 내 글과 내가 신고한 글은 서버가 뺀다.
  Future<List<PublicPost>> publicFeed({required bool latest}) async {
    final rows = await _db.rpc('friend_feed_list', params: {'sort': latest ? 'latest' : 'top'}) as List;
    return [for (final r in rows) PublicPost.fromMap(Map<String, dynamic>.from(r as Map))];
  }

  /// 내 글을 다른 사람에게 공개하거나 내린다. 공개는 서버의 공개 확인을 통과해야 한다.
  Future<PublishResult> publishPost(int postId, bool on) async {
    final r = await _ai({'action': 'publish_post', 'post_id': postId, 'on': on});
    return PublishResult(r['public'] == true, (r['reason'] ?? '') as String);
  }

  Future<bool> answeredToday(int questionId) async {
    final rows = await _db.from('friend_feed_posts').select('id').eq('question_id', questionId).limit(1);
    return rows.isNotEmpty;
  }

  Future<int> createPost(int? questionId, String body) async {
    final row = await _db.from('friend_feed_posts').insert({'user_id': uid, 'question_id': questionId, 'body': body}).select('id').single();
    return row['id'] as int;
  }

  Future<void> react(int postId) => _ai({'action': 'feed_react', 'post_id': postId});

  // ---- 이용권·계정 ----
  Future<void> passInterest(String plan) => _db.from('friend_pass_interest').insert({'user_id': uid, 'plan': plan});

  Future<void> addIdea(String body) => _db.from('friend_ideas').insert({'user_id': uid, 'body': body});

  Future<void> deleteEverything() async {
    try {
      await _db.storage.from('friend-avatars').remove(['$uid/avatar']);
    } catch (_) {}
    try {
      await _db.from('friend_reports').delete().eq('user_id', uid);
    } catch (_) {}
    _discover = null;
    try {
      await _db.rpc('friend_delete_me');
      await _db.auth.signOut();
      return;
    } catch (_) {}
    await _db.from('friend_friends').delete().eq('user_id', uid);
    await _db.from('friend_feed_posts').delete().eq('user_id', uid);
    await _db.from('friend_users').delete().eq('id', uid);
    await _db.auth.signOut();
  }
}
