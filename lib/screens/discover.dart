import 'dart:async';

import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../data/local.dart';
import '../data/models.dart';
import '../data/public.dart';
import '../data/repo.dart';
import '../data/track.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'create.dart';

/// 발견 탭: Feeler가 만든 친구와 다른 사람이 공개한 AI 친구를 한 명씩 본다. 목록은 서버에서 온다.
class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});
  @override
  State<DiscoverScreen> createState() => DiscoverScreenState();
}

class DiscoverScreenState extends State<DiscoverScreen> {
  String gender = '모두';
  String query = '';
  bool searching = false;
  int idx = 0;
  final page = PageController();
  List<PublicFriend>? all;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    page.dispose();
    super.dispose();
  }

  Future<void> load({bool force = false}) async {
    try {
      final l = await Repo.i.discover(force: force);
      if (!mounted) return;
      setState(() {
        all = l;
        failed = false;
        if (idx >= shown.length) idx = 0;
      });
    } catch (_) {
      if (mounted) setState(() => failed = all == null);
    }
  }

  List<PublicFriend> get shown => (all ?? const <PublicFriend>[])
      .where((p) => gender == '모두' || p.gender == gender)
      .where((p) => query.isEmpty || p.name.contains(query) || p.intro.contains(query) || p.interests.any((i) => i.contains(query)) || p.personality.any((i) => i.contains(query)))
      .toList();

  Future<void> _report(PublicFriend p) async {
    final reason = await pickReport(context, '이 친구 신고하기');
    if (reason == null || !mounted) return;
    try {
      await Repo.i.report('friend', p.id, reason);
      Track.event('report', {'kind': 'friend'});
      if (!mounted) return;
      setState(() {
        all = all?.where((x) => x.id != p.id).toList();
        idx = 0;
      });
      if (page.hasClients) page.jumpToPage(0);
      toast(context, '신고했어요. 이 친구는 더 보이지 않아요.');
    } catch (_) {
      if (mounted) toast(context, '신고하지 못했어요. 잠시 뒤에 다시 해 주세요.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = shown;
    return SafeArea(
      bottom: false,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 8, 6),
          child: SizedBox(
            height: 40,
            child: searching
                ? Row(children: [
                    Expanded(
                      child: TextField(
                        autofocus: true,
                        style: FT.body(),
                        onChanged: (v) => setState(() {
                          query = v.trim();
                          idx = 0;
                        }),
                        decoration: fDeco(hint: '이름, 관심사로 찾기').copyWith(
                          isDense: true,
                          prefixIcon: const Padding(padding: EdgeInsets.only(left: 12, right: 6), child: Icon(Ph.magnifyingGlass, size: 18, color: FC.muted)),
                          prefixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 18),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        ),
                      ),
                    ),
                    Pressable(
                      onTap: () => setState(() {
                        searching = false;
                        query = '';
                      }),
                      child: Padding(padding: const EdgeInsets.fromLTRB(14, 8, 12, 8), child: Text('취소', style: FT.label(FC.ink))),
                    ),
                  ])
                : Row(children: [
                    Text('발견', style: FT.title()),
                    const Spacer(),
                    Seg(
                        options: const ['여자', '남자', '모두'],
                        value: gender,
                        onChanged: (g) => setState(() {
                              gender = g;
                              idx = 0;
                              if (page.hasClients) page.jumpToPage(0);
                            })),
                    const SizedBox(width: 4),
                    RoundBtn(Icons.search_rounded, sticker: 'search', onTap: () => setState(() => searching = true)),
                  ]),
          ),
        ),
        Expanded(
          child: all == null
              ? Center(
                  child: failed
                      ? EmptyNote('친구들을 불러오지 못했어요', '인터넷 연결을 확인하고 다시 해 주세요.',
                          sticker: 'compass', action: MiniBtn('다시 불러오기', onTap: () => load(force: true)))
                      : const CircularProgressIndicator(strokeWidth: 2, color: FC.ink),
                )
              : l.isEmpty
                  ? Center(
                      child: (all!.isEmpty)
                          ? const EmptyNote('아직 공개된 친구가 없어요', '친구 정보에서 내 친구를 공개하면 여기에 올라와요.', sticker: 'compass')
                          : const EmptyNote('찾는 친구가 없어요', '다른 이름이나 관심사로 찾아 보세요', sticker: 'search'))
                  : ValueListenableBuilder(
                      valueListenable: Local.changed,
                      builder: (context, _, _) => PageView.builder(
                        controller: page,
                        itemCount: l.length,
                        onPageChanged: (i) => setState(() => idx = i),
                        itemBuilder: (_, i) => RefreshIndicator(
                          color: FC.ink,
                          backgroundColor: FC.card,
                          onRefresh: () => load(force: true),
                          child: _PublicCard(p: l[i], onReport: () => _report(l[i])),
                        ),
                      ),
                    ),
        ),
        if (l.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: 12, top: 4),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < l.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(color: i == idx ? FC.accent : const Color(0xFFDCDCDA), shape: BoxShape.circle),
                ),
            ]),
          ),
      ]),
    );
  }
}

/// 신고 이유를 고른다. 고르지 않고 닫으면 null.
Future<String?> pickReport(BuildContext context, String title) => showFSheet<String>(context,
    title: title,
    builder: (ctx) => ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(24, 0, 24, 12), children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('신고하면 나에게는 바로 보이지 않고, Feeler가 확인해요.', style: FT.label(FC.ink2), textAlign: TextAlign.center),
          ),
          for (final r in reportReasons)
            PickRow(
              leading: const SizedBox(width: 4),
              trailing: const Icon(Ph.caretRight, size: 16, color: FC.muted),
              title: r,
              onTap: () => Navigator.pop(ctx, r),
            ),
        ]));

class _PublicCard extends StatelessWidget {
  final PublicFriend p;
  final VoidCallback onReport;
  const _PublicCard({required this.p, required this.onReport});

  Widget _tag(Widget child) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.32), borderRadius: BorderRadius.circular(6)),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final following = Local.follows.contains(p.id);
    final tagStyle = FT.caption(Colors.white).copyWith(fontSize: 11, fontWeight: FontWeight.w500);
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AspectRatio(
          aspectRatio: 0.98,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(fit: StackFit.expand, children: [
              Image.asset(faceOf(p.face).asset, fit: BoxFit.cover, alignment: const Alignment(0, -0.4)),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0.6, 1], colors: [Color(0x00000000), Color(0xB3000000)]),
                ),
              ),
              if (p.official) Positioned(left: 14, top: 14, child: _tag(Text('Feeler 친구', style: tagStyle))),
              Positioned(
                right: 14,
                top: 14,
                child: _tag(Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Ph.heartFill, size: 11, color: Colors.white),
                  const SizedBox(width: 4),
                  Text(comma(p.followers + (following ? 1 : 0)), style: tagStyle),
                ])),
              ),
              Positioned(
                left: 18,
                right: 18,
                bottom: 16,
                child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Flexible(child: Text(p.name, style: FT.display(Colors.white), maxLines: 1, overflow: TextOverflow.ellipsis)),
                  const SizedBox(width: 8),
                  Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('AI 친구', style: FT.label(Colors.white70))),
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: Text(p.madeBy, style: FT.label(FC.muted), maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (!p.official) RoundBtn(Icons.more_horiz_rounded, size: 32, color: FC.muted, onTap: onReport),
          Lip(
            onTap: () {
              if (!following) Track.event('follow');
              Local.toggleFollow(p.id).catchError((_) {
                if (context.mounted) toast(context, '팔로우하지 못했어요.');
              });
            },
            radius: 999,
            height: 32,
            alignment: Alignment.center,
            color: following ? FC.card : FC.accent,
            borderColor: following ? const Color(0xFFDCDCDA) : null,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text(following ? '팔로잉' : '팔로우', style: FT.label(following ? FC.ink : Colors.white).copyWith(fontWeight: FontWeight.w600)),
          ),
        ]),
        const SizedBox(height: 10),
        Text(p.intro, style: FT.body()),
        const SizedBox(height: 14),
        Wrap(spacing: 6, runSpacing: 8, children: [for (final x in [...p.personality, ...p.interests]) FChip(x)]),
        const SizedBox(height: 20),
        FButton('친구끼리 대화하기', onTap: () async {
          final mine = await Repo.i.friends();
          if (context.mounted) startDuo(context, p, mine);
        }),
      ]),
    );
  }
}

/// 내 친구를 골라 친구끼리 대화를 연다.
Future<void> startDuo(BuildContext context, PublicFriend p, List<Friend> mine) async {
  if (mine.isEmpty) {
    toast(context, '먼저 내 친구를 만들어 주세요.');
    startCreate(context);
    return;
  }
  Friend? pick = mine.length == 1 ? mine.first : null;
  pick ??= await showFSheet<Friend>(context,
      title: '${josa(p.name, '과', '와')} 대화할 내 친구',
      builder: (ctx) => ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(24, 0, 24, 12), children: [
            for (final f in mine)
              PickRow(
                leading: FaceAvatar(f.face, size: 44),
                trailing: const Icon(Ph.caretRight, size: 16, color: FC.muted),
                title: f.name,
                sub: f.relation,
                onTap: () => Navigator.pop(ctx, f),
              ),
          ]));
  if (pick == null || !context.mounted) return;
  Track.event('duo_open', {'public': p.id});
  Navigator.of(context).push(slide(DuoChatScreen(mine: pick, other: p)));
}

/// 친구끼리 대화. 내 친구와 공개된 친구가 나누는 말을 AI가 그때그때 만든다(서버 friend-ai의 duo).
/// 대화는 저장하지 않는다. 화면을 나가면 사라진다.
class DuoChatScreen extends StatefulWidget {
  final Friend mine;
  final PublicFriend other;
  const DuoChatScreen({super.key, required this.mine, required this.other});
  @override
  State<DuoChatScreen> createState() => _DuoChatScreenState();
}

class _DuoChatScreenState extends State<DuoChatScreen> {
  final lines = <DuoLine>[];
  final input = TextEditingController();
  final scroll = ScrollController();
  bool busy = false; // 서버를 기다리거나 받은 말을 한 줄씩 보여 주는 중
  String typingWho = 'a';
  String? note; // 상한에 닿았을 때 서버가 준 안내
  bool failed = false;
  int? remaining;
  int _run = 0;

  @override
  void initState() {
    super.initState();
    _next();
  }

  /// 다음 몇 줄을 받아 한 줄씩 보여 준다. said가 있으면 내가 끼어든 말이다.
  Future<void> _next({String? said}) async {
    if (busy) return;
    final run = ++_run;
    final history = [...lines];
    setState(() {
      busy = true;
      failed = false;
      typingWho = 'a';
      if (said != null) lines.add(DuoLine('me', said));
    });
    _down();
    try {
      final r = await Repo.i.duo(widget.mine.id, widget.other.id, history, message: said);
      Track.event('duo_turn', {'interject': said != null});
      if (!mounted || run != _run) return;
      remaining = r.remaining;
      for (var i = 0; i < r.lines.length; i++) {
        setState(() => typingWho = r.lines[i].who);
        await Future.delayed(Duration(milliseconds: i == 0 ? 300 : 1100));
        if (!mounted || run != _run) return;
        setState(() => lines.add(r.lines[i]));
        _down();
      }
    } on LimitReached catch (e) {
      if (mounted) setState(() => note = e.message ?? '오늘은 여기까지예요. 내일 또 만나요.');
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted && run == _run) setState(() => busy = false);
    }
  }

  void _down() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scroll.hasClients) scroll.animateTo(scroll.position.maxScrollExtent + 120, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      });

  void send() {
    final t = input.text.trim();
    if (t.isEmpty || busy || note != null) return;
    input.clear();
    _next(said: t);
  }

  @override
  void dispose() {
    _run++;
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  Widget _bubble(String who, String text) {
    if (who == 'me') {
      return Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 3),
        child: Align(
          alignment: Alignment.centerRight,
          child: BubbleBox(me: true, maxWidth: 260, child: ActionText(text, style: FT.body(), actionColor: FC.ink2)),
        ),
      );
    }
    final face = who == 'a' ? widget.mine.face : widget.other.face;
    final name = who == 'a' ? widget.mine.name : widget.other.name;
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 3),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        FaceAvatar(face, size: 32),
        const SizedBox(width: 8),
        Flexible(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text(name, style: FT.caption(FC.ink2).copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(width: 4),
              Text(who == 'a' ? '내 친구' : widget.other.ownerLabel, style: FT.caption()),
            ]),
            const SizedBox(height: 3),
            BubbleBox(maxWidth: 260, child: ActionText(text, style: FT.body(), actionColor: FC.muted)),
          ]),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GScaffold(
      quiet: true,
      body: Column(children: [
        TopBar(children: [
          RoundBtn(Icons.chevron_left_rounded, onTap: () => Navigator.of(context).maybePop()),
          Expanded(
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              FaceAvatar(widget.mine.face, size: 28),
              const SizedBox(width: 8),
              Flexible(child: Text('${widget.mine.name} · ${widget.other.name}', style: FT.heading(), maxLines: 1, overflow: TextOverflow.ellipsis)),
              const SizedBox(width: 8),
              FaceAvatar(widget.other.face, size: 28),
            ]),
          ),
          const SizedBox(width: 40),
        ]),
        Expanded(
          child: ListView(controller: scroll, padding: const EdgeInsets.fromLTRB(16, 16, 16, 16), children: [
            NoteBox('내 친구 ${josa(widget.mine.name, '과', '와')} ${widget.other.ownerLabel} ${josa(widget.other.name, '이', '가')} 이야기해요. 아래에서 끼어들 수 있어요.\n둘 다 AI예요. 이 대화는 저장되지 않아요.',
                sticker: 'rocket'),
            for (final l in lines) _bubble(l.who, l.text),
            if (!busy && note == null && !failed && lines.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Center(child: MiniBtn('이어서 듣기', onTap: _next)),
              ),
            if (failed)
              Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Column(children: [
                  Text('대화를 불러오지 못했어요.', style: FT.caption()),
                  const SizedBox(height: 8),
                  MiniBtn('다시 해 보기', onTap: _next),
                ]),
              ),
            if (note != null) Padding(padding: const EdgeInsets.only(top: 18), child: NoteBox(note!, sticker: 'clock')),
            if (busy)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(children: [
                  FaceAvatar(typingWho == 'a' ? widget.mine.face : widget.other.face, size: 32),
                  const SizedBox(width: 8),
                  Text('입력 중…', style: FT.caption()),
                ]),
              ),
          ]),
        ),
        ChatBar(controller: input, hint: '끼어들기…', maxLength: 200, onSend: (_) => send()),
      ]),
    );
  }
}
