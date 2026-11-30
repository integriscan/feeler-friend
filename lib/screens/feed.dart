import 'package:flutter/material.dart';

import '../data/local.dart';
import '../data/models.dart';
import '../data/repo.dart';
import '../data/public.dart';
import '../data/track.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'discover.dart' show pickReport;
import 'shell.dart';

/// 피드: 오늘의 질문 카드 + 내 답과 내 친구들의 반응 + 다른 사람들이 공개한 속마음.
/// 내 글은 내가 공개를 켜고 공개 확인을 통과했을 때만 다른 사람에게 보인다.
class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});
  @override
  State<FeedScreen> createState() => FeedScreenState();
}

class FeedScreenState extends State<FeedScreen> {
  Map<String, Friend> friends = {};
  FeedQuestion? question;
  bool answered = false;
  List<FeedPost>? posts;
  String? error;
  bool latest = false;
  List<PublicPost>? others; // null = 불러오는 중
  bool othersFailed = false;
  final sharing = <int>{}; // 공개 확인을 기다리는 내 글

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> loadOthers() async {
    try {
      final o = await Repo.i.publicFeed(latest: latest);
      if (mounted) {
        setState(() {
          others = o;
          othersFailed = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          others ??= const [];
          othersFailed = true;
        });
      }
    }
  }

  Future<void> _reportPost(PublicPost post) async {
    final reason = await pickReport(context, '이 글 신고하기');
    if (reason == null || !mounted) return;
    try {
      await Repo.i.report('post', '${post.id}', reason);
      Track.event('report', {'kind': 'post'});
      if (!mounted) return;
      setState(() => others = others?.where((x) => x.id != post.id).toList());
      toast(context, '신고했어요. 이 글은 더 보이지 않아요.');
    } catch (_) {
      if (mounted) toast(context, '신고하지 못했어요. 잠시 뒤에 다시 해 주세요.');
    }
  }

  /// 내 글을 다른 사람에게 공개하거나 내린다.
  Future<void> _share(FeedPost post, bool on) async {
    if (sharing.contains(post.id)) return;
    setState(() => sharing.add(post.id));
    try {
      final r = await Repo.i.publishPost(post.id, on);
      if (on) Track.event('feed_publish', {'ok': r.public, 'from': 'card'});
      if (!mounted) return;
      // 기다리는 사이 목록을 새로 불러왔을 수 있어서, 지금 목록에서 같은 글을 찾아 바꾼다.
      setState(() {
        post.isPublic = r.public;
        for (final x in posts ?? const <FeedPost>[]) {
          if (x.id == post.id) x.isPublic = r.public;
        }
      });
      toast(context, r.public ? '다른 사람들에게도 공개했어요.' : (on ? '공개하지 못했어요. ${r.reason}' : '공개를 내렸어요.'));
    } on LimitReached catch (e) {
      if (mounted) toast(context, e.message ?? '지금은 공개할 수 없어요.');
    } catch (_) {
      if (mounted) toast(context, '지금은 바꾸지 못했어요. 잠시 뒤에 다시 해 주세요.');
    } finally {
      if (mounted) setState(() => sharing.remove(post.id));
    }
  }

  Future<void> load() async {
    loadOthers();
    try {
      final fl = await Repo.i.friends();
      final p = await Repo.i.posts();
      if (!mounted) return;
      setState(() {
        friends = {for (final f in fl) f.id: f};
        posts = p;
        error = null;
      });
      if (fl.isEmpty) return;
      final q = await Repo.i.todayQuestion();
      final a = q == null ? false : await Repo.i.answeredToday(q.id);
      if (mounted) {
        setState(() {
          question = q;
          answered = a;
        });
      }
    } on LimitReached catch (e) {
      if (mounted) setState(() => error = e.message);
    } catch (_) {
      if (mounted) setState(() => posts ??= []);
    }
  }

  Future<void> answer() async {
    final q = question!;
    // 올렸으면 문자열이 온다. 비어 있지 않으면 화면에 알려 줄 말이다(공개 확인 결과).
    final posted = await Navigator.of(context).push<String>(slide(FeedAnswerScreen(question: q, asker: friends[q.friendId])));
    if (posted == null) return;
    load();
    if (posted.isNotEmpty && mounted) toast(context, posted);
  }

  @override
  Widget build(BuildContext context) {
    final p = posts;
    final q = question;
    return SafeArea(
      bottom: false,
      child: Column(children: [
        TabHeader('피드', actions: [
          RoundBtn(Icons.inbox_outlined, sticker: 'drawer', onTap: () => Navigator.of(context).push(slide(DrawerScreen(posts: p ?? [], friends: friends)))),
        ]),
        Expanded(
          child: p == null
              ? const Center(child: CircularProgressIndicator(strokeWidth: 2, color: FC.ink))
              : RefreshIndicator(color: FC.ink, backgroundColor: FC.card,
                  onRefresh: load,
                  child: ListView(padding: const EdgeInsets.fromLTRB(20, 10, 20, 20), children: [
                    if (friends.isEmpty) const EmptyNote('친구를 먼저 만들어 주세요', '매일 밤 친구가 질문을 건네고, 내 답에 친구들이 반응해요.', sticker: 'diary'),
                    if (q != null && !answered) ...[
                      _QuestionCard(asker: friends[q.friendId], question: q.question, onAnswer: answer),
                      const SizedBox(height: 32),
                    ],
                    if (error != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: NoteBox(error!, sticker: 'clock')),
                    if (friends.isNotEmpty) ...[
                      const SectionTitle('내 속마음'),
                      const SizedBox(height: 12),
                    ],
                    if (p.isEmpty && friends.isNotEmpty) const EmptyNote('아직 올린 글이 없어요', '질문에 답하면 내 친구들이 각자 반응해요.', sticker: 'letter'),
                    for (final post in p) ...[_PostCard(post: post, friends: friends, busy: sharing.contains(post.id), onShare: (on) => _share(post, on)), const SizedBox(height: 12)],
                    const SizedBox(height: 24),
                    Text('다른 사람들의 속마음', style: FT.sub()),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Seg(
                          options: const ['추천순', '최신순'],
                          value: latest ? '최신순' : '추천순',
                          onChanged: (v) {
                            setState(() {
                              latest = v == '최신순';
                              others = null;
                            });
                            loadOthers();
                          }),
                    ),
                    const SizedBox(height: 12),
                    if (others == null)
                      const Padding(padding: EdgeInsets.symmetric(vertical: 28), child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: FC.ink))))
                    else if (others!.isEmpty)
                      othersFailed
                          ? EmptyNote('불러오지 못했어요', '인터넷 연결을 확인하고 다시 해 주세요.', sticker: 'letter', action: MiniBtn('다시 불러오기', onTap: loadOthers))
                          : const EmptyNote('아직 공개된 속마음이 없어요', '질문에 답할 때 공개를 켜면 여기에 올라와요.', sticker: 'letter')
                    else
                      for (final op in others!) Padding(padding: const EdgeInsets.only(bottom: 12), child: _PublicCard(post: op, onReport: () => _reportPost(op))),
                  ]),
                ),
        ),
      ]),
    );
  }
}

/// 오늘 친구가 보낸 질문. 이 화면에서 색을 쓰는 곳은 여기 하나뿐이다.
class _QuestionCard extends StatelessWidget {
  final Friend? asker;
  final String question;
  final VoidCallback onAnswer;
  const _QuestionCard({required this.asker, required this.question, required this.onAnswer});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: FC.accentSoft, borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            if (asker != null) ...[FaceAvatar(asker!.face, size: 28), const SizedBox(width: 8)],
            Expanded(child: Text('오늘의 질문 · ${josa(asker?.name ?? '친구', '이', '가')} 물어봤어요', style: FT.label(FC.accentInk))),
          ]),
          const SizedBox(height: 14),
          Text(question, style: FT.sub().copyWith(fontSize: 18, height: 26 / 18)),
          const SizedBox(height: 18),
          FButton('답하기', height: 46, onTap: onAnswer),
        ]),
      );
}

/// 질문 인용(글 카드 안). 왼쪽에 선 하나.
class _AskBox extends StatelessWidget {
  final String? face;
  final String who;
  final String question;
  const _AskBox({required this.face, required this.who, required this.question});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(12, 2, 0, 2),
        decoration: const BoxDecoration(border: Border(left: BorderSide(color: Color(0xFFDCDCDA), width: 2))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            if (face != null) ...[FaceAvatar(face!, size: 18), const SizedBox(width: 6)],
            Expanded(child: Text(who, style: FT.caption())),
          ]),
          const SizedBox(height: 4),
          Text(question, style: FT.label(FC.ink2).copyWith(fontSize: 14, height: 20 / 14)),
        ]),
      );
}

class _PostCard extends StatelessWidget {
  final FeedPost post;
  final Map<String, Friend> friends;
  /// 공개를 켜고 끄는 동작. null이면 상태만 보여 준다(속마음 서랍).
  final ValueChanged<bool>? onShare;
  /// 공개 확인을 기다리는 중
  final bool busy;
  const _PostCard({required this.post, required this.friends, this.onShare, this.busy = false});
  @override
  Widget build(BuildContext context) {
    final asker = post.askerId == null ? null : friends[post.askerId];
    return FCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (post.question != null)
          _AskBox(face: asker?.face, who: '${josa(asker?.name ?? '친구', '이', '가')} 물어봤어요 · ${post.createdAt.month}월 ${post.createdAt.day}일', question: post.question!),
        const SizedBox(height: 12),
        Text(post.body, style: FT.body()),
        const SizedBox(height: 12),
        if (post.reactions.isEmpty)
          Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('친구들이 읽고 있어요…', style: FT.caption()))
        else
          for (final r in post.reactions)
            if (friends[r.friendId] != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  FaceAvatar(friends[r.friendId]!.face, size: 28),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [Text(friends[r.friendId]!.name, style: FT.label(FC.ink).copyWith(fontWeight: FontWeight.w600)), const SizedBox(width: 4), const AiBadge()]),
                      const SizedBox(height: 2),
                      ActionText(r.body, style: FT.label(), actionColor: FC.muted, showAction: friends[r.friendId]!.showAction),
                    ]),
                  ),
                ]),
              ),
        Row(children: [
          Icon(post.isPublic ? Ph.globe : Ph.lockSimple, size: 14, color: FC.muted),
          const SizedBox(width: 4),
          Expanded(child: Text(post.isPublic ? '다른 사람들에게도 공개 중' : '내 친구들에게만 보여요', style: FT.caption(), maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (onShare != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: busy ? null : () => onShare!(!post.isPublic),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 0, 6),
                child: Text(busy ? '확인 중…' : (post.isPublic ? '내리기' : '공개하기'), style: FT.caption(busy ? FC.muted : FC.ink2).copyWith(fontWeight: FontWeight.w600)),
              ),
            ),
        ]),
        const Divider(height: 14, thickness: 1, color: FC.line),
        // 공개한 글은 다른 사람도 같은 열쇠(p_글번호)로 반응을 누른다.
        ReactionRow(keyPrefix: post.isPublic ? 'p_${post.id}' : 'mine_${post.id}', base: post.isPublic ? post.counts : const [0, 0, 0, 0, 0], comments: post.reactions.length, onComments: null),
      ]),
    );
  }
}

/// 피드 답 쓰기
class FeedAnswerScreen extends StatefulWidget {
  final FeedQuestion question;
  final Friend? asker;
  const FeedAnswerScreen({super.key, required this.question, this.asker});
  @override
  State<FeedAnswerScreen> createState() => _FeedAnswerScreenState();
}

class _FeedAnswerScreenState extends State<FeedAnswerScreen> {
  final c = TextEditingController();
  bool busy = false;
  bool share = false; // 다른 사람에게도 공개. 기본은 꺼짐.

  Future<void> post() async {
    setState(() => busy = true);
    try {
      final id = await Repo.i.createPost(widget.question.id, c.text.trim());
      Track.event('feed_answer', {'len': c.text.trim().length, 'share': share});
      try {
        await Repo.i.react(id);
      } catch (_) {}
      var msg = '';
      if (share) {
        try {
          final r = await Repo.i.publishPost(id, true);
          Track.event('feed_publish', {'ok': r.public, 'from': 'answer'});
          msg = r.public ? '다른 사람들에게도 공개했어요.' : '내 친구들에게만 올렸어요. ${r.reason}';
        } on LimitReached catch (e) {
          msg = '내 친구들에게만 올렸어요. ${e.message ?? ''}';
        } catch (_) {
          msg = '내 친구들에게만 올렸어요. 공개 확인을 하지 못했어요.';
        }
      }
      if (mounted) Navigator.of(context).pop(msg);
    } catch (_) {
      if (mounted) {
        setState(() => busy = false);
        toast(context, '올리지 못했어요.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.asker;
    return GScaffold(
      body: SafeArea(
        child: Column(children: [
          const NavHeader('오늘의 질문'),
          Expanded(
            child: FList(padding: const EdgeInsets.fromLTRB(20, 14, 20, 12), children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (a != null) ...[FaceAvatar(a.face, size: 36), const SizedBox(width: 10)],
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${josa(a?.name ?? '친구', '이', '가')} 물어봤어요', style: FT.caption(FC.ink2).copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    BubbleBox(maxWidth: 320, child: Text(widget.question.question, style: FT.bodyM())),
                  ]),
                ),
              ]),
              const SizedBox(height: 20),
              Container(
                decoration: BoxDecoration(color: FC.soft, borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Column(children: [
                  TextField(
                    controller: c,
                    autofocus: true,
                    minLines: 5,
                    maxLines: 8,
                    maxLength: 200,
                    style: FT.body(),
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(border: InputBorder.none, counterText: '', hintText: '한 줄이어도 좋아요', hintStyle: FT.body(FC.muted)),
                  ),
                  Align(alignment: Alignment.centerRight, child: Text('${c.text.length}/200', style: FT.caption())),
                ]),
              ),
              const SizedBox(height: 14),
              Container(
                decoration: BoxDecoration(color: FC.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: FC.line, width: 1)),
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('다른 사람에게도 공개', style: FT.bodyM()),
                      const SizedBox(height: 1),
                      Text('질문과 내 답, 내 이름이 피드에 보여요', style: FT.caption()),
                    ]),
                  ),
                  Switch.adaptive(value: share, activeTrackColor: FC.accent, onChanged: busy ? null : (v) => setState(() => share = v)),
                ]),
              ),
              const SizedBox(height: 10),
              NoteBox(
                share
                    ? '올리기 전에 내용을 확인해요. 연락처·주소·학교 이름이 있거나 기준에 맞지 않으면 내 친구들에게만 보여요.'
                    : '내 친구들에게만 보여요. 친구들이 각자 반응하고, 다른 사람은 볼 수 없어요.',
                sticker: share ? 'globe' : 'lock',
              ),
            ]),
          ),
          Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 16), child: FButton('올리기', busy: busy, onTap: c.text.trim().isEmpty ? null : post)),
        ]),
      ),
    );
  }
}

/// 반응 5종 + 댓글 수
class ReactionRow extends StatelessWidget {
  final String keyPrefix;
  final List<int> base;
  final int comments;
  final VoidCallback? onComments;
  const ReactionRow({super.key, required this.keyPrefix, required this.base, required this.comments, this.onComments});

  static const stickers = ['heart', 'face', 'thumb', 'sparkle', 'gift'];

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: Local.changed,
        builder: (_, _, _) {
          final r = Local.reacted;
          return Row(children: [
            for (var i = 0; i < 5; i++) ...[
              Builder(builder: (_) {
                final on = r.contains('${keyPrefix}_$i');
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    Local.toggleReact('${keyPrefix}_$i');
                    Track.event('feed_react_tap', {'i': i});
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(icOf(stickers[i], fill: on), size: 18, color: on ? FC.accent : FC.muted),
                      const SizedBox(width: 3),
                      SizedBox(width: 20, child: Text('${base[i] + (on ? 1 : 0)}', style: FT.caption(on ? FC.accentInk : FC.muted))),
                    ]),
                  ),
                );
              }),
              const SizedBox(width: 6),
            ],
            const Spacer(),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onComments,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Ph.chatCircle, size: 18, color: FC.muted),
                  const SizedBox(width: 3),
                  Text('$comments', style: FT.caption()),
                ]),
              ),
            ),
          ]);
        },
      );
}

/// 다른 사람이 공개한 속마음. 반응 수는 실제로 누른 수이고, 댓글 자리에는 글쓴이의 AI 친구들이 남긴 반응이 보인다.
class _PublicCard extends StatelessWidget {
  final PublicPost post;
  final VoidCallback onReport;
  const _PublicCard({required this.post, required this.onReport});
  @override
  Widget build(BuildContext context) {
    final asker = post.askerName;
    return FCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFEDEDEB)),
            child: Text(post.author.isEmpty ? '?' : post.author.characters.first, style: FT.label(FC.ink2).copyWith(fontWeight: FontWeight.w600, height: 1.2)),
          ),
          const SizedBox(width: 8),
          Flexible(child: Text(post.author, style: FT.bodyM(), maxLines: 1, overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 6),
          Text(_ago(post.createdAt), style: FT.caption()),
          const Spacer(),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onReport,
            child: const Padding(padding: EdgeInsets.fromLTRB(12, 4, 0, 4), child: Icon(Ph.dotsThree, size: 20, color: FC.muted)),
          ),
        ]),
        const SizedBox(height: 14),
        if (post.question != null && post.question!.isNotEmpty) ...[
          _AskBox(face: post.askerFace, who: '${josa(asker == null || asker.isEmpty ? '친구' : asker, '이', '가')} 물어봤어요', question: post.question!),
          const SizedBox(height: 12),
        ],
        Text(post.body, style: FT.body()),
        const Divider(height: 26, thickness: 1, color: FC.line),
        ReactionRow(
          keyPrefix: 'p_${post.id}',
          base: post.counts,
          comments: post.reactions.length,
          onComments: () => showFSheet(context,
              title: '친구들의 반응',
              sticker: 'bubble',
              builder: (ctx) => ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(20, 4, 20, 16), children: [
                    if (post.reactions.isEmpty)
                      Padding(padding: const EdgeInsets.symmetric(vertical: 18), child: Text('아직 반응이 없어요.', style: FT.label(FC.muted), textAlign: TextAlign.center)),
                    for (final r in post.reactions)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          FaceAvatar(r.face, size: 28),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [Text(r.name, style: FT.label(FC.ink).copyWith(fontWeight: FontWeight.w600)), const SizedBox(width: 4), const AiBadge()]),
                              const SizedBox(height: 2),
                              ActionText(r.body, style: FT.label(), actionColor: FC.muted),
                            ]),
                          ),
                        ]),
                      ),
                    const SizedBox(height: 12),
                    NoteBox('${post.author} 님의 AI 친구들이 남긴 반응이에요. 다른 사람은 아이콘으로만 반응할 수 있어요.', sticker: 'bubble'),
                  ])),
        ),
      ]),
    );
  }
}

String _ago(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return '방금';
  if (d.inHours < 1) return '${d.inMinutes}분 전';
  if (d.inDays < 1) return '${d.inHours}시간 전';
  if (d.inDays == 1) return '어제';
  if (d.inDays < 7) return '${d.inDays}일 전';
  return '${t.month}월 ${t.day}일';
}

/// 속마음 서랍: 내가 답한 속마음이 모인다
class DrawerScreen extends StatelessWidget {
  final List<FeedPost> posts;
  final Map<String, Friend> friends;
  const DrawerScreen({super.key, required this.posts, required this.friends});
  @override
  Widget build(BuildContext context) => GScaffold(
        body: SafeArea(bottom: false, 
          child: Column(children: [
            const NavHeader('속마음 서랍'),
            Expanded(
              child: posts.isEmpty
                  ? const Center(child: EmptyNote('첫 번째 속마음을 남겨 보세요', '친구가 보낸 질문에 답하면 여기에 쌓여요.', sticker: 'drawer'))
                  : FList(safeBottom: true, padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), children: [
                      for (final p in posts) ...[_PostCard(post: p, friends: friends), const SizedBox(height: 12)],
                    ]),
            ),
          ]),
        ),
      );
}
