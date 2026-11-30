import 'package:flutter/material.dart';

import '../data/local.dart';
import '../data/models.dart';
import '../data/repo.dart';
import '../data/track.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'create.dart';
import 'friend_info.dart';
import 'all.dart';
import 'call.dart';
import 'photo.dart';

/// 채팅방. 글을 읽는 화면이라 장식은 줄이고 말풍선 대비를 높였다.
class ChatScreen extends StatefulWidget {
  final Friend friend;
  final bool fresh;
  const ChatScreen({super.key, required this.friend, this.fresh = false});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _Item {
  final ChatMsg? msg;
  final String? memoryNote;
  _Item.msg(this.msg) : memoryNote = null;
  _Item.memo(this.memoryNote) : msg = null;
}

class _ChatScreenState extends State<ChatScreen> {
  late Friend f = widget.friend;
  final items = <_Item>[];
  final input = TextEditingController();
  final scroll = ScrollController();
  bool loading = true;
  bool typing = false;
  bool suggestLoading = false;
  List<String> suggestions = [];
  int? remaining;

  @override
  void initState() {
    super.initState();
    input.addListener(() => setState(() {}));
    load();
  }

  Future<void> load() async {
    try {
      final msgs = await Repo.i.messages(f.id);
      items
        ..clear()
        ..addAll(msgs.map(_Item.msg));
      setState(() => loading = false);
      _toBottom();
      Repo.i.remainingToday().then((r) => mounted ? setState(() => remaining = r) : null);
      // 친구가 먼저 말을 건다(첫 대화). 이미 대화가 있으면 서버가 null을 준다.
      if (msgs.isEmpty) {
        setState(() => typing = true);
        final g = await Repo.i.greet(f.id);
        if (!mounted) return;
        setState(() {
          typing = false;
          if (g != null) items.add(_Item.msg(ChatMsg(role: 'ai', body: g, createdAt: DateTime.now())));
        });
        if (g != null) Track.event('greet_shown');
        _toBottom();
        await askSuggest();
      }
    } on LimitReached catch (e) {
      if (mounted) setState(() => typing = false);
      _limit(e);
    } catch (_) {
      if (mounted) {
        setState(() {
          loading = false;
          typing = false;
        });
        toast(context, '불러오지 못했어요. 인터넷 연결을 확인해 주세요.');
      }
    }
  }

  void _toBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent + 200, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      });

  Future<void> askSuggest() async {
    setState(() {
      suggestLoading = true;
      suggestions = [];
    });
    _toBottom();
    try {
      final s = await Repo.i.suggest(f.id);
      if (mounted) setState(() => suggestions = s);
    } on LimitReached catch (e) {
      if (mounted) toast(context, e.kind == 'suggest_limit' ? '오늘 추천 답은 다 썼어요. 직접 말해 볼까요?' : (e.message ?? '잠시 뒤에 다시 해 주세요.'));
    } catch (_) {
      if (mounted) toast(context, '추천 답을 만들지 못했어요.');
    } finally {
      if (mounted) setState(() => suggestLoading = false);
      _toBottom();
    }
  }

  Future<void> send(String text, {bool suggested = false}) async {
    final t = text.trim();
    if (t.isEmpty || typing) return;
    if (suggested) Track.event('suggest_used');
    final model = Local.model(f.id);
    final cost = Local.modelCost(model);
    if (cost > 0 && !await Local.spend(cost, '${josa(f.name, '과', '와')} 대화 ($model 챗)')) {
      await Local.setExtra(f.id, 'model', 'Basic');
      if (mounted) toast(context, '코인이 모자라서 Basic 챗으로 바꿨어요');
    }
    input.clear();
    setState(() {
      suggestions = [];
      items.add(_Item.msg(ChatMsg(role: 'user', body: t, createdAt: DateTime.now())));
      typing = true;
    });
    _toBottom();
    try {
      final r = await Repo.i.chat(f.id, t);
      Track.event('msg_sent', {'n': items.where((x) => x.msg?.role == 'user').length, 'suggested': suggested, 'memories': r.memories.length});
      if (!mounted) return;
      setState(() {
        typing = false;
        remaining = r.remaining ?? remaining;
        if (r.message != null) items.add(_Item.msg(ChatMsg(role: 'ai', body: r.message!, createdAt: DateTime.now())));
        for (final m in r.memories) {
          items.add(_Item.memo(m.body));
        }
      });
      _toBottom();
    } on LimitReached catch (e) {
      if (mounted) setState(() => typing = false);
      _limit(e);
    } catch (_) {
      if (!mounted) return;
      setState(() => typing = false);
      toast(context, '보내지 못했어요. 잠시 뒤에 다시 해 주세요.');
    }
  }

  void _limit(LimitReached e) {
    if (!mounted) return;
    if (e.kind == 'limit') {
      setState(() => remaining = 0);
      showFSheet(context,
          title: '오늘 무료 대화를 다 썼어요',
          sticker: 'moon',
          builder: (ctx) => Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('내일 아침에 다시 30번 이야기할 수 있어요.\n더 길게 이야기하고 싶다면 이용권을 살펴보세요.', style: FT.body(FC.ink2), textAlign: TextAlign.center),
                  const SizedBox(height: 20),
                  FButton('상점 보기', onTap: () {
                    Navigator.pop(ctx);
                    Navigator.of(context).push(slide(const StoreScreen()));
                  }),
                ]),
              ));
    } else {
      toast(context, e.message ?? '지금은 친구들이 잠깐 쉬고 있어요.');
    }
  }

  Future<void> openInfo() async {
    final changed = await Navigator.of(context).push<Friend?>(slide(FriendInfoScreen(friend: f)));
    if (changed != null && mounted) setState(() => f = changed);
    if (changed == null && mounted) {
      // 지워졌을 수 있다
      final list = await Repo.i.friends();
      if (!list.any((x) => x.id == f.id) && mounted) Navigator.of(context).pop();
    }
  }

  Future<void> openPhoto() async {
    final sent = await Navigator.of(context).push<bool>(slide(PhotoScreen(friend: f)));
    if (sent == true) load();
  }

  Future<void> switchFriend() async {
    final list = await Repo.i.friends();
    if (!mounted) return;
    showFSheet(context,
        title: '내 친구 (${list.length}/5)',
        builder: (ctx) => ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(24, 0, 24, 8), children: [
              for (final x in list)
                PickRow(
                  leading: FaceAvatar(x.face, size: 44),
                  title: x.name,
                  sub: x.relation,
                  selected: x.id == f.id,
                  onTap: () {
                    Navigator.pop(ctx);
                    if (x.id != f.id) Navigator.of(context).pushReplacement(slide(ChatScreen(friend: x)));
                  },
                ),
              if (list.length < 5)
                PickRow(
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(color: FC.soft, shape: BoxShape.circle),
                    child: const Icon(Ph.plus, size: 18, color: FC.ink),
                  ),
                  title: '새 친구 만들기',
                  sub: '지금 친구는 그대로 남아요',
                  onTap: () {
                    Navigator.pop(ctx);
                    startCreate(context);
                  },
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 10, 8, 4),
                child: Text('베타에서는 친구를 5명까지 만들 수 있어요.', style: FT.caption(), textAlign: TextAlign.center),
              ),
            ]));
  }

  Future<void> pickModel() => showFSheet(context,
      title: '대화 모델',
      builder: (ctx) => ValueListenableBuilder(
            valueListenable: Local.changed,
            builder: (ctx, _, _) {
              final cur = Local.model(f.id);
              return Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
                    decoration: BoxDecoration(color: FC.soft, borderRadius: BorderRadius.circular(12)),
                    child: Row(children: [
                      Expanded(child: Text('내 코인', style: FT.label(FC.ink2))),
                      CoinPill(Local.coins),
                      const SizedBox(width: 12),
                      MiniBtn('충전', onTap: () {
                        Navigator.pop(ctx);
                        Navigator.of(context).push(slide(const StoreScreen()));
                      }),
                    ]),
                  ),
                  const SizedBox(height: 8),
                  for (final (id, desc) in [('Basic', '가볍게 이야기할 때'), ('Plus', '자연스럽고 풍성한 대화'), ('Ultra', '기억과 공감이 가장 좋은 대화')])
                    PickRow(
                      leading: Icon(cur == id ? Ph.checkCircleFill : Ph.circle, color: cur == id ? FC.accent : const Color(0xFFD4D4D2), size: 22),
                      title: '$id 챗',
                      sub: desc,
                      selected: cur == id,
                      trailing: Local.modelCost(id) == 0 ? Text('무료', style: FT.label(FC.ink2)) : CoinPill(Local.modelCost(id)),
                      onTap: () {
                        Local.setExtra(f.id, 'model', id);
                        Track.event('model_pick', {'model': id});
                      },
                    ),
                  const SizedBox(height: 10),
                  Text('메시지를 보낼 때마다 코인이 쓰여요.\n모자라면 Basic 챗으로 바뀌어요.\n베타에서는 모델에 따라 답이 달라지지 않고 코인만 쓰여요.', style: FT.caption(), textAlign: TextAlign.center),
                ]),
              );
            },
          ));

  @override
  Widget build(BuildContext context) {
    return GScaffold(
      quiet: true,
      body: Column(children: [
        TopBar(children: [
          RoundBtn(Icons.chevron_left_rounded, onTap: () => Navigator.of(context).pop()),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: switchFriend,
              child: Row(children: [
                FaceAvatar(f.face, size: 36),
                const SizedBox(width: 10),
                Flexible(child: Text(f.name, style: FT.heading(), maxLines: 1, overflow: TextOverflow.ellipsis)),
                const SizedBox(width: 5),
                const AiBadge(),
                const SizedBox(width: 2),
                const Icon(Ph.caretDown, size: 14, color: FC.muted),
              ]),
            ),
          ),
          RoundBtn(Icons.photo_camera_outlined, sticker: 'polaroid', onTap: openPhoto),
          RoundBtn(Icons.call_outlined, sticker: 'phone', onTap: () => Navigator.of(context).push(slide(CallScreen(friend: f)))),
          const SizedBox(width: 2),
          ValueListenableBuilder(
            valueListenable: Local.changed,
            builder: (_, _, _) => Pressable(
              onTap: pickModel,
              child: Container(
                height: 30,
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.fromLTRB(11, 0, 8, 0),
                decoration: BoxDecoration(color: FC.soft, borderRadius: BorderRadius.circular(999)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(Local.model(f.id), style: FT.label(FC.ink).copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(width: 3),
                  const Icon(Ph.caretDown, size: 12, color: FC.ink2),
                ]),
              ),
            ),
          ),
        ]),
        ValueListenableBuilder(
          valueListenable: Local.changed,
          builder: (_, _, _) => Local.extras(f.id)['strip_off'] == true
              ? const SizedBox()
              : Pressable(
                  onTap: openPhoto,
                  child: Container(
                    decoration: const BoxDecoration(color: FC.soft),
                    padding: const EdgeInsets.fromLTRB(20, 2, 8, 2),
                    child: Row(children: [
                      const Icon(Ph.image, size: 16, color: FC.ink2),
                      const SizedBox(width: 8),
                      Expanded(child: Text('${josa(f.name, '이', '가')} 여러 가지 사진을 보내 줘요', style: FT.label(FC.ink2))),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Local.setExtra(f.id, 'strip_off', true),
                        child: const Padding(padding: EdgeInsets.all(10), child: Icon(Ph.x, size: 14, color: FC.muted)),
                      ),
                    ]),
                  ),
                ),
        ),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator(strokeWidth: 2, color: FC.ink))
              : ListView(controller: scroll, padding: const EdgeInsets.fromLTRB(16, 24, 16, 14), children: [
                  Center(
                    child: Pressable(
                      onTap: openInfo,
                      child: Column(children: [
                        FaceAvatar(f.face, size: 84),
                        const SizedBox(height: 12),
                        Text(f.name, style: FT.sub()),
                        const SizedBox(height: 2),
                        Text('${f.relation} · AI 친구', style: FT.caption()),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 18),
                  NoteBox('${josa(f.name, '은', '는')} AI로 만든 가상 친구예요. 대화는 친구의 답을 만드는 데만 쓰고 다른 사람에게 보이지 않아요.'),
                  ..._buildItems(),
                  if (typing) const SizedBox(height: 12),
                  if (typing) _Typing(face: f.face),
                  if (suggestLoading || suggestions.isNotEmpty) _suggestBlock(),
                ]),
        ),
        _inputBar(),
      ]),
    );
  }

  List<Widget> _buildItems() {
    final out = <Widget>[];
    DateTime? lastDay;
    for (final it in items) {
      if (it.memoryNote != null) {
        out.add(Padding(
          padding: const EdgeInsets.only(top: 6, left: 40),
          child: Align(
            alignment: Alignment.centerLeft,
            child: _MemoChip(text: it.memoryNote!, onTap: openInfo),
          ),
        ));
        continue;
      }
      final m = it.msg!;
      final d = DateTime(m.createdAt.year, m.createdAt.month, m.createdAt.day);
      if (lastDay == null || d != lastDay) {
        out.add(_DateDivider(d));
        lastDay = d;
      }
      out.add(const SizedBox(height: 12));
      if (m.role == 'user') {
        out.add(_MeBubble(m, onEdit: () {
          input.text = m.body;
          input.selection = TextSelection.collapsed(offset: m.body.length);
        }));
      } else {
        out.add(_AiBubble(m, face: f.face, showAction: f.showAction, onAvatar: openInfo, friendName: f.name));
      }
    }
    return out;
  }

  Widget _suggestBlock() => Padding(
        padding: const EdgeInsets.only(top: 22),
        child: Column(children: [
          Row(children: [
            Expanded(child: Text('이렇게 답해 볼까요?', style: FT.label(FC.ink2).copyWith(fontWeight: FontWeight.w600))),
            if (!suggestLoading)
              Pressable(
                onTap: askSuggest,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Ph.arrowsClockwise, size: 14, color: FC.muted),
                    const SizedBox(width: 3),
                    Text('다시', style: FT.caption()),
                  ]),
                ),
              ),
          ]),
          const SizedBox(height: 8),
          if (suggestLoading)
            for (var i = 0; i < 3; i++) const _SkeletonRow()
          else
            for (final s in suggestions)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Lip(
                  onTap: () => send(s, suggested: true),
                  expand: true,
                  radius: 14,
                  padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
                  child: Row(children: [
                    Expanded(child: ActionText(s, style: FT.body(FC.ink), actionColor: FC.muted)),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        input.text = s;
                        input.selection = TextSelection.collapsed(offset: s.length);
                        setState(() => suggestions = []);
                      },
                      child: const Padding(padding: EdgeInsets.symmetric(horizontal: 10, vertical: 2), child: Icon(Ph.pencilSimple, size: 16, color: FC.muted)),
                    ),
                  ]),
                ),
              ),
        ]),
      );

  Widget _inputBar() => ChatBar(
        controller: input,
        hint: '메시지 보내기',
        maxLength: 500,
        onSend: send,
        leading: RoundBtn(Icons.add_rounded,
            onTap: () => soon(context, '사진 보내기', '내 사진을 보내면 친구가 보고 이야기해 주는 기능이에요. 베타에서는 아직 열리지 않았어요.')),
        fieldTrailing: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            final t = input.text;
            final sel = (input.selection.isValid ? input.selection.baseOffset : t.length).clamp(0, t.length);
            input.text = '${t.substring(0, sel)}**${t.substring(sel)}';
            input.selection = TextSelection.collapsed(offset: sel + 1);
          },
          child: Tooltip(
            message: '행동 묘사 넣기',
            child: Container(
              width: 32,
              height: 40,
              alignment: Alignment.center,
              child: Text('＊', style: FT.bodyM(FC.muted).copyWith(height: 1.1)),
            ),
          ),
        ),
        idleAction: Opacity(opacity: suggestLoading ? 0.4 : 1, child: RoundBtn(Icons.auto_fix_high_rounded, sticker: 'wand', onTap: suggestLoading ? null : askSuggest)),
      );
}

String _time(DateTime t) {
  final ap = t.hour < 12 ? '오전' : '오후';
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$ap $h:${t.minute.toString().padLeft(2, '0')}';
}

class _DateDivider extends StatelessWidget {
  final DateTime d;
  const _DateDivider(this.d);
  @override
  Widget build(BuildContext context) {
    const w = ['월', '화', '수', '목', '금', '토', '일'];
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 2),
      child: Center(child: Text('${d.month}월 ${d.day}일 ${w[d.weekday - 1]}요일', style: FT.caption())),
    );
  }
}

class _AiBubble extends StatefulWidget {
  final ChatMsg m;
  final String face;
  final bool showAction;
  final VoidCallback onAvatar;
  final String friendName;
  const _AiBubble(this.m, {required this.face, required this.showAction, required this.onAvatar, required this.friendName});
  @override
  State<_AiBubble> createState() => _AiBubbleState();
}

class _AiBubbleState extends State<_AiBubble> {
  int rate = 0; // 1 좋아요, -1 별로예요

  Widget _rate(int v, IconData on, IconData off) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          setState(() => rate = rate == v ? 0 : v);
          if (rate == v) Track.event('msg_rate', {'v': v});
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Icon(rate == v ? on : off, size: 15, color: rate == v ? FC.accent : FC.muted),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final m = widget.m;
    final cost = (stripAction(m.body).length ~/ 10 + 8).clamp(8, 20);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      builder: (_, v, child) => Opacity(opacity: v.clamp(0.0, 1.0), child: child),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        GestureDetector(onTap: widget.onAvatar, child: FaceAvatar(widget.face, size: 32)),
        const SizedBox(width: 8),
        Flexible(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (m.photo != null)
              SizedBox(width: 220, height: 220, child: ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.asset(m.photo!, fit: BoxFit.cover))),
            if (m.photo != null && m.body.isNotEmpty) const SizedBox(height: 8),
            if (m.body.isNotEmpty)
              BubbleBox(child: ActionText(m.body, style: FT.body().copyWith(fontSize: Local.chatFont), actionColor: FC.muted, showAction: widget.showAction)),
            const SizedBox(height: 5),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text(_time(m.createdAt), style: FT.caption().copyWith(fontSize: 11)),
              if (m.body.isNotEmpty) ...[
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => soon(context, '목소리로 듣기',
                      '${josa(widget.friendName, '이', '가')} 이 말을 목소리로 읽어 주는 기능이에요. 한 번 듣는 데 코인 $cost개가 들어요. 베타에서는 아직 열리지 않았어요.'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Ph.speakerHigh, size: 15, color: FC.muted),
                      const SizedBox(width: 3),
                      Text('$cost', style: FT.caption().copyWith(fontSize: 11)),
                    ]),
                  ),
                ),
                const SizedBox(width: 4),
                _rate(1, Ph.thumbsUpFill, Ph.thumbsUp),
                _rate(-1, Ph.thumbsDownFill, Ph.thumbsDown),
              ],
            ]),
          ]),
        ),
      ]),
    );
  }
}

class _MeBubble extends StatelessWidget {
  final ChatMsg m;
  final VoidCallback onEdit;
  const _MeBubble(this.m, {required this.onEdit});
  @override
  Widget build(BuildContext context) => Row(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.end, children: [
        GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onEdit,
            child: const Padding(padding: EdgeInsets.fromLTRB(6, 6, 6, 1), child: Icon(Ph.pencilSimple, size: 13, color: FC.muted))),
        Text(_time(m.createdAt), style: FT.caption().copyWith(fontSize: 11)),
        const SizedBox(width: 6),
        Flexible(
          child: Padding(
            padding: EdgeInsets.zero,
            child: BubbleBox(me: true, maxWidth: 260, child: ActionText(m.body, style: FT.body().copyWith(fontSize: Local.chatFont), actionColor: FC.ink2)),
          ),
        ),
      ]);
}

class _Typing extends StatefulWidget {
  final String face;
  const _Typing({required this.face});
  @override
  State<_Typing> createState() => _TypingState();
}

class _TypingState extends State<_Typing> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Row(children: [
        FaceAvatar(widget.face, size: 32),
        const SizedBox(width: 8),
        BubbleBox(
          padding: const EdgeInsets.fromLTRB(14, 15, 14, 13),
          child: AnimatedBuilder(
            animation: c,
            builder: (_, _) => Row(mainAxisSize: MainAxisSize.min, children: [
              for (var i = 0; i < 3; i++)
                Builder(builder: (_) {
                  // 점 세 개가 차례로 진해진다
                  final t = ((c.value - i * 0.18) % 1.0 + 1.0) % 1.0;
                  final up = t < 0.4 ? (1 - (t / 0.2 - 1).abs()) : 0.0;
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2.5),
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(color: Color.lerp(const Color(0xFFC8C8C6), FC.ink2, up), shape: BoxShape.circle),
                  );
                }),
            ]),
          ),
        ),
      ]);
}

class _MemoChip extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  const _MemoChip({required this.text, required this.onTap});
  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Ph.bookOpen, size: 13, color: FC.muted),
          const SizedBox(width: 4),
          Flexible(child: Text('기억 노트에 적었어요 · $text', style: FT.caption().copyWith(fontSize: 11), overflow: TextOverflow.ellipsis)),
        ]),
      );
}

class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow();
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(color: FC.soft, borderRadius: BorderRadius.circular(14)),
        child: Container(height: 8, width: 160, decoration: BoxDecoration(color: const Color(0xFFE4E4E2), borderRadius: BorderRadius.circular(4))),
      );
}
