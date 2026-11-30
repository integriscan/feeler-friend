import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/catalog.dart';
import '../data/catalog.dart' as cat show faces;
import '../data/local.dart';
import '../data/repo.dart';
import '../data/track.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'chat.dart';
import 'onboarding.dart';
import 'shell.dart';

/// 만들기 1/2: 이름, 성별, 관계
class CreateStep1 extends StatefulWidget {
  final String nickname;
  const CreateStep1({super.key, required this.nickname});
  @override
  State<CreateStep1> createState() => _CreateStep1State();
}

class _CreateStep1State extends State<CreateStep1> {
  final name = TextEditingController();
  String relation = '친구';
  String gender = '여자';
  bool get ok => name.text.trim().isNotEmpty && name.text.trim().length <= 8;

  @override
  Widget build(BuildContext context) {
    return GScaffold(
      body: SafeArea(
        child: Column(children: [
          const NavHeader('새 친구 만들기'),
          const _Progress(step: 1),
          Expanded(
            child: FList(padding: const EdgeInsets.fromLTRB(20, 24, 20, 16), children: [
              Text('어떤 친구를\n만들까요?', style: FT.display()),
              const SizedBox(height: 8),
              Text('이름·성별·관계는 나중에 바꿀 수 있어요.', style: FT.label(FC.muted)),
              const SizedBox(height: 32),
              CardTitle('pencil', '친구 이름', trailing: Text('${name.text.trim().length}/8', style: FT.caption())),
              const SizedBox(height: 10),
              FField(controller: name, hint: '예: 하린', max: 8, onChanged: (_) => setState(() {})),
              const SizedBox(height: 28),
              const CardTitle('face', '성별'),
              const SizedBox(height: 10),
              Wrap(spacing: 6, children: [for (final g in ['여자', '남자']) FChip(g, selected: g == gender, onTap: () => setState(() => gender = g))]),
              const SizedBox(height: 28),
              const CardTitle('heart', '나와의 관계'),
              const SizedBox(height: 10),
              Wrap(spacing: 6, runSpacing: 8, children: [
                for (final r in relations) FChip(r, selected: r == relation, onTap: () => setState(() => relation = r)),
              ]),
              const SizedBox(height: 12),
              Text('친구·선배는 반말, 후배·멘토는 존댓말로 이야기해요.', style: FT.caption()),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: FButton('다음',
                onTap: ok
                    ? () => Navigator.of(context).push(slide(CreateStep2(nickname: widget.nickname, name: name.text.trim(), relation: relation, gender: gender)))
                    : null),
          ),
        ]),
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  final int step;
  const _Progress({required this.step});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
        child: Row(children: [
          for (var i = 1; i <= 2; i++) ...[
            Expanded(child: Container(height: 3, decoration: BoxDecoration(color: i <= step ? FC.accent : FC.line, borderRadius: BorderRadius.circular(2)))),
            if (i < 2) const SizedBox(width: 4),
          ],
        ]),
      );
}

/// 만들기 2/2: 위 절반 큰 사진, 스타일, 처음 이야기, 현실 시간
class CreateStep2 extends StatefulWidget {
  final String nickname;
  final String name;
  final String relation;
  final String gender;
  const CreateStep2({super.key, required this.nickname, required this.name, required this.relation, this.gender = '여자'});
  @override
  State<CreateStep2> createState() => _CreateStep2State();
}

class _CreateStep2State extends State<CreateStep2> {
  final page = PageController();
  final sc = ScrollController();
  bool past = false; // 사진을 지나 흰 판까지 스크롤했는지
  // 1단계에서 고른 성별의 얼굴을 앞에 둔다
  late final faces = [...cat.faces.where((f) => f.gender == widget.gender), ...cat.faces.where((f) => f.gender != widget.gender)];
  int faceIdx = 0;
  bool custom = false;
  int? preset;
  final pers = <String>[];
  final ints = <String>[];
  String story = '';
  final storyCtrl = TextEditingController();
  bool realtime = true;
  bool busy = false;

  bool get ok => custom ? (pers.length == 2 && ints.isNotEmpty) : preset != null;

  @override
  void initState() {
    super.initState();
    sc.addListener(() {
      final p = sc.offset > 418 - MediaQuery.of(context).padding.top;
      if (p != past) setState(() => past = p);
    });
  }

  @override
  void dispose() {
    sc.dispose();
    page.dispose();
    storyCtrl.dispose();
    super.dispose();
  }

  void pickStory(String k) {
    setState(() {
      story = k;
      storyCtrl.text = fillStory(storyPresets[k] ?? '', widget.name, widget.nickname);
    });
  }

  void toggle(List<String> list, String v, int max) => setState(() {
        if (list.contains(v)) {
          list.remove(v);
        } else {
          if (list.length >= max) list.removeAt(0);
          list.add(v);
        }
      });

  Future<void> create() async {
    setState(() => busy = true);
    final p = preset == null ? null : stylePresets[preset!];
    final face = faces[faceIdx].id;
    showDialog(context: context, barrierDismissible: false, barrierColor: Colors.black.withValues(alpha: 0.4), builder: (_) => _Creating(face: face, name: widget.name));
    try {
      final f = await Repo.i.createFriend({
        'name': widget.name,
        'relation': widget.relation,
        'face': face,
        'style': custom ? null : p!.name,
        'personality': custom ? pers : p!.personality,
        'interests': custom ? ints : p!.interests,
        'first_story': storyCtrl.text.trim(),
        'realtime': realtime,
      });
      Track.event('friend_created', {'face': face, 'relation': widget.relation, 'style': custom ? 'custom' : p!.name, 'story': story});
      await Local.setExtra(f.id, 'gender', widget.gender);
      await Future.delayed(const Duration(milliseconds: 1200));
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(slide(const Shell()), (_) => false);
      Navigator.of(context).push(slide(ChatScreen(friend: f, fresh: true)));
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop();
      setState(() => busy = false);
      toast(context, e.toString().contains('friend_limit') ? '친구는 5명까지 만들 수 있어요.' : '만들지 못했어요. 인터넷 연결을 확인해 주세요.');
    }
  }

  Widget _glass(String label, {String? sticker, required VoidCallback onTap}) => Pressable(
        onTap: onTap,
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.36), borderRadius: BorderRadius.circular(999)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (sticker != null) ...[Icon(icOf(sticker), size: 14, color: Colors.white), const SizedBox(width: 5)],
            Text(label, style: FT.label(Colors.white)),
          ]),
        ),
      );

  void _pickFace() => showFSheet(context,
      title: '얼굴 고르기',
      builder: (ctx) => GridView.count(
            shrinkWrap: true,
            crossAxisCount: 3,
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.8,
            children: [
              for (var i = 0; i < faces.length; i++)
                Pressable(
                  onTap: () {
                    Navigator.pop(ctx);
                    page.jumpToPage(i);
                  },
                  child: Container(
                    padding: EdgeInsets.all(i == faceIdx ? 3 : 0),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: i == faceIdx ? Border.all(color: FC.accent, width: 2) : null),
                    child: ClipRRect(borderRadius: BorderRadius.circular(i == faceIdx ? 9 : 12), child: Image.asset(faces[i].asset, fit: BoxFit.cover, width: double.infinity, height: double.infinity)),
                  ),
                ),
            ],
          ));

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return GScaffold(
      backgroundColor: FC.navy,
      // 사진과 아래 판을 한 Stack에 둔다. (sliver 두 개로 나누면 앞 sliver가 뒤 sliver 위에 그려져서 겹친 부분이 가려진다.)
      body: Stack(children: [
        SingleChildScrollView(
        controller: sc,
        physics: const ClampingScrollPhysics(),
        child: Stack(children: [
          SizedBox(
            height: 452,
            child: Stack(children: [
              PageView.builder(
                controller: page,
                itemCount: faces.length,
                onPageChanged: (i) => setState(() => faceIdx = i),
                itemBuilder: (_, i) => Image.asset(faces[i].asset, fit: BoxFit.cover, width: double.infinity),
              ),
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0, 0.22, 0.7, 1], colors: [Color(0x66000000), Color(0x00000000), Color(0x00000000), Color(0x80000000)]),
                    ),
                  ),
                ),
              ),
              Positioned(top: top + 6, left: 6, child: RoundBtn(Icons.chevron_left_rounded, color: Colors.white, onTap: () => Navigator.of(context).pop())),
              Positioned(top: top + 10, right: 16, child: _glass('얼굴 전체 보기', onTap: _pickFace)),
              Positioned(left: 6, top: 206, child: RoundBtn(Icons.chevron_left_rounded, color: Colors.white, onTap: () => page.previousPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut))),
              Positioned(right: 6, top: 206, child: RoundBtn(Icons.chevron_right_rounded, color: Colors.white, onTap: () => page.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut))),
              Positioned(
                bottom: 68,
                left: 0,
                right: 0,
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  _glass('업로드', sticker: 'lock', onTap: () => soon(context, '업로드', '내가 가진 사진으로 친구 얼굴을 정하는 기능이에요. 베타에서는 준비된 얼굴 중에서만 고를 수 있어요.')),
                  const SizedBox(width: 8),
                  _glass('AI로 생성', sticker: 'lock', onTap: () => soon(context, 'AI로 생성', '원하는 분위기를 적으면 새 얼굴을 만들어 주는 기능이에요. 베타에서는 아직 열리지 않았어요.')),
                ]),
              ),
              Positioned(
                bottom: 48,
                left: 0,
                right: 0,
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var i = 0; i < faces.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(color: i == faceIdx ? Colors.white : Colors.white.withValues(alpha: 0.45), shape: BoxShape.circle),
                    ),
                ]),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 418),
            child: Container(
              decoration: const BoxDecoration(color: FC.bg, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Flexible(child: Text(widget.name, style: FT.display(), maxLines: 1, overflow: TextOverflow.ellipsis)),
                  const SizedBox(width: 8),
                  Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('${widget.relation} · AI 친구', style: FT.label(FC.muted))),
                  const Spacer(),
                  const Padding(padding: EdgeInsets.only(bottom: 6), child: _Progress2()),
                ]),
                const SizedBox(height: 28),
                const SectionTitle('어떤 성격일까요?'),
                const SizedBox(height: 12),
                Seg(options: const ['추천 스타일', '직접 고르기'], value: custom ? '직접 고르기' : '추천 스타일', expand: true, onChanged: (v) => setState(() => custom = v == '직접 고르기')),
                const SizedBox(height: 12),
                if (!custom)
                  for (var i = 0; i < stylePresets.length; i++) ...[
                    StyleCard(
                      title: stylePresets[i].name,
                      desc: stylePresets[i].desc.replaceAll('{f}', widget.name),
                      selected: preset == i,
                      onTap: () => setState(() => preset = i),
                    ),
                    const SizedBox(height: 10),
                  ]
                else
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const SizedBox(height: 4),
                    Text('성격 2개 (${pers.length}/2)', style: FT.bodyM()),
                    const SizedBox(height: 10),
                    Wrap(spacing: 6, runSpacing: 8, children: [for (final p in personalities) FChip(p, selected: pers.contains(p), onTap: () => toggle(pers, p, 2))]),
                    const SizedBox(height: 22),
                    Text('관심사 3개까지 (${ints.length}/3)', style: FT.bodyM()),
                    const SizedBox(height: 10),
                    Wrap(spacing: 6, runSpacing: 8, children: [for (final p in interestsAll) FChip(p, selected: ints.contains(p), onTap: () => toggle(ints, p, 3))]),
                  ]),
                const SizedBox(height: 32),
                const SectionTitle('둘은 어떻게 알게 됐을까요?'),
                const SizedBox(height: 4),
                Text('처음 이야기를 고르면 ${josa(widget.name, '이', '가')} 기억하고 대화를 시작해요.', style: FT.caption()),
                const SizedBox(height: 14),
                Wrap(spacing: 6, runSpacing: 8, children: [for (final k in storyPresets.keys) FChip(k, selected: story == k, onTap: () => pickStory(k))]),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(color: FC.soft, borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Column(children: [
                    TextField(
                      controller: storyCtrl,
                      maxLines: 5,
                      minLines: 3,
                      maxLength: 500,
                      style: FT.body(),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(border: InputBorder.none, counterText: '', hintText: '칩을 고르거나 직접 써 주세요. 비워 둬도 괜찮아요.', hintStyle: FT.body(FC.muted)),
                    ),
                    Row(children: [
                      Expanded(child: Text('이용권을 쓰면 4배 더 길게', style: FT.caption())),
                      Text('${storyCtrl.text.length}/500', style: FT.caption()),
                    ]),
                  ]),
                ),
                const SizedBox(height: 10),
                MiniBtn('처음 이야기 써 주기', expand: true, onTap: () {
                  if (story.isEmpty || story == '직접 쓰기') {
                    toast(context, '위에서 이야기 칩을 먼저 골라 주세요');
                    return;
                  }
                  pickStory(story);
                  toast(context, '고른 이야기로 다시 썼어요');
                }),
                const SizedBox(height: 28),
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('지금 시간에 맞춰 이야기하기', style: FT.bodyM()),
                      const SizedBox(height: 1),
                      Text('아침엔 "잘 잤어?", 밤엔 "얼른 자"처럼요', style: FT.caption()),
                    ]),
                  ),
                  Switch.adaptive(value: realtime, activeTrackColor: FC.accent, onChanged: (v) => setState(() => realtime = v)),
                ]),
                const SizedBox(height: 28),
                Row(children: [
                  SizedBox(width: 92, child: FButton('이전', secondary: true, onTap: () => Navigator.of(context).pop())),
                  const SizedBox(width: 8),
                  Expanded(child: FButton('대화 시작하기', busy: busy, onTap: ok ? create : null)),
                ]),
                if (!ok) Padding(padding: const EdgeInsets.only(top: 10), child: Center(child: Text(custom ? '성격 2개와 관심사를 하나 이상 골라 주세요' : '추천 스타일을 하나 골라 주세요', style: FT.caption()))),
                SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
              ]),
            ),
          ),
        ]),
      ),
        // 상태 표시줄 자리: 사진 위에서는 어둡게, 흰 판 위에서는 흰 띠로 덮는다.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: past ? top : top + 10,
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: past ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: past ? FC.bg : null,
                  gradient: past ? null : const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x99000000), Color(0x00000000)]),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

class _Progress2 extends StatelessWidget {
  const _Progress2();
  @override
  Widget build(BuildContext context) => Text('2 / 2', style: FT.caption());
}

/// 만드는 중
class _Creating extends StatelessWidget {
  final String face;
  final String name;
  const _Creating({required this.face, required this.name});

  @override
  Widget build(BuildContext context) => Center(
        child: SizedBox(
          width: 280,
          child: Material(
            color: FC.card,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(
                  width: 104,
                  height: 104,
                  child: Stack(alignment: Alignment.center, children: [
                    const SizedBox(width: 104, height: 104, child: CircularProgressIndicator(strokeWidth: 2, color: FC.accent, backgroundColor: FC.line)),
                    FaceAvatar(face, size: 88),
                  ]),
                ),
                const SizedBox(height: 22),
                Text('${josa(name, '이', '가')} 오고 있어요', style: FT.sub(), textAlign: TextAlign.center),
                const SizedBox(height: 6),
                Text('처음 이야기를 읽고\n첫 인사를 준비하고 있어요', style: FT.label(FC.muted), textAlign: TextAlign.center),
              ]),
            ),
          ),
        ),
      );
}

// 다른 화면에서 새 친구 만들기를 시작할 때
Future<void> startCreate(BuildContext context) async {
  final me = await Repo.i.me();
  if (!context.mounted) return;
  Navigator.of(context).push(slide(CreateStep1(nickname: (me?['nickname'] as String?) ?? '너')));
}

