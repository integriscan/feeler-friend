import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../data/local.dart';
import '../data/models.dart';
import '../data/repo.dart';
import '../data/track.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'onboarding.dart';

/// 친구 정보. 바뀐 Friend를 pop으로 돌려준다.
class FriendInfoScreen extends StatefulWidget {
  final Friend friend;
  const FriendInfoScreen({super.key, required this.friend});
  @override
  State<FriendInfoScreen> createState() => _FriendInfoScreenState();
}

class _FriendInfoScreenState extends State<FriendInfoScreen> {
  late Friend f = widget.friend;

  bool publishing = false;

  Future<void> save(Map<String, dynamic> data) async {
    try {
      await Repo.i.updateFriend(f.id, data);
      const shown = {'name', 'face', 'personality', 'interests'};
      if (data.keys.any(shown.contains)) await republish();
    } catch (_) {
      if (mounted) toast(context, '저장하지 못했어요.');
    }
  }

  /// 발견 탭에 공개하거나 내린다. 공개는 서버의 공개 확인을 통과해야 한다.
  Future<void> setPublic(bool on, {bool quiet = false}) async {
    if (publishing) return;
    setState(() => publishing = true);
    try {
      final r = await Repo.i.publishFriend(f.id, on);
      Local.setExtraCached(f.id, 'public', r.public);
      Repo.i.forgetDiscover();
      if (on) Track.event('friend_publish', {'ok': r.public});
      if (!mounted) return;
      if (r.public) {
        if (!quiet) toast(context, '발견 탭에 공개했어요.');
      } else if (on) {
        toast(context, r.reason.isEmpty ? '공개하지 못했어요.' : '공개하지 못했어요. ${r.reason}');
      } else if (!quiet) {
        toast(context, '공개를 내렸어요.');
      }
    } on LimitReached catch (e) {
      Local.setExtraCached(f.id, 'public', false);
      if (mounted) toast(context, e.message ?? '지금은 공개할 수 없어요.');
    } catch (_) {
      if (mounted) toast(context, '지금은 바꾸지 못했어요. 잠시 뒤에 다시 해 주세요.');
    } finally {
      if (mounted) setState(() => publishing = false);
    }
  }

  /// 공개 중인 친구의 보이는 내용(이름·한마디·성격·관심사·얼굴·성별)을 고치면 서버가 공개를 내린다.
  /// 고친 내용으로 공개 확인을 다시 받는다.
  Future<void> republish() async {
    if (x['public'] != true) return;
    Local.setExtraCached(f.id, 'public', false);
    await setPublic(true, quiet: true);
  }

  Future<void> pickChips(
    String title,
    List<String> all,
    List<String> current,
    int max,
    String column,
  ) async {
    final sel = [...current];
    final r = await showFSheet<List<String>>(
      context,
      title: title,
      sticker: column == 'personality' ? 'sparkle' : 'palette',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 10,
                children: [
                  for (final x in all)
                    FChip(
                      x,
                      selected: sel.contains(x),
                      onTap: () => set(() {
                        if (sel.contains(x)) {
                          sel.remove(x);
                        } else {
                          if (sel.length >= max) sel.removeAt(0);
                          sel.add(x);
                        }
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: FButton(
                      '취소',
                      secondary: true,
                      onTap: () => Navigator.pop(ctx),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FButton(
                      '저장',
                      onTap: sel.isEmpty ? null : () => Navigator.pop(ctx, sel),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (r == null) return;
    setState(() {
      if (column == 'personality') f.personality = r;
      if (column == 'interests') f.interests = r;
    });
    await save({column: r});
  }

  Future<void> editBasics() async {
    final name = TextEditingController(text: f.name);
    String rel = f.relation;
    final ok = await showFSheet<bool>(
      context,
      title: '이름과 관계',
      sticker: 'pencil',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            8,
            24,
            16 + MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FField(controller: name, hint: '이름', max: 8),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                children: [
                  for (final r in relations)
                    FChip(
                      r,
                      selected: r == rel,
                      onTap: () => set(() => rel = r),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              FButton('저장', onTap: () => Navigator.pop(ctx, true)),
            ],
          ),
        ),
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;
    setState(() {
      f.name = name.text.trim();
      f.relation = rel;
    });
    await save({'name': f.name, 'relation': f.relation});
  }

  Future<void> remove() async {
    final yes = await confirm(
      context,
      '${josa(f.name, '을', '를')} 보낼까요?',
      '대화와 기억 노트가 모두 지워지고 되돌릴 수 없어요.',
      ok: '보내기',
      danger: true,
    );
    if (!yes) return;
    await Repo.i.deleteFriend(f.id);
    if (mounted) Navigator.of(context).pop(null);
  }

  Map<String, dynamic> get x => Local.extras(f.id);

  /// 공개 한마디. 화면을 그릴 때마다 지금 값을 읽는다(저장 직후에도 바로 보이게).
  String get one => (x['oneliner'] ?? '').toString();
  String get gender => x['gender'] ?? faceOf(f.face).gender;

  Widget _go(String t) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(t, style: FT.label(FC.muted)),
      const SizedBox(width: 6),
      const Icon(Ph.caretRight, size: 16, color: FC.muted),
    ],
  );

  Widget _chipCard(
    String sticker,
    String title,
    List<Widget> chips, {
    Widget? trailing,
  }) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CardTitle(sticker, title, trailing: trailing),
        const SizedBox(height: 10),
        Wrap(spacing: 6, runSpacing: 8, children: chips),
      ],
    ),
  );

  Future<void> editOneliner() async {
    final c = TextEditingController(text: x['oneliner'] ?? '');
    final r = await showFSheet<String>(
      context,
      title: '공개 한마디',
      sticker: 'globe',
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          4,
          24,
          16 + MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('발견 탭에서 다른 사람에게 보이는 소개예요.', style: FT.label(FC.ink2)),
            const SizedBox(height: 10),
            FField(controller: c, hint: '예: 시험 기간엔 같이 공부해 주는 친구', max: 40),
            const SizedBox(height: 12),
            FButton('저장', onTap: () => Navigator.pop(ctx, c.text.trim())),
          ],
        ),
      ),
    );
    if (r == null) return;
    final was = x['public'] == true;
    await Local.setExtra(f.id, 'oneliner', r);
    if (!was) return;
    if (r.isEmpty) {
      await setPublic(false);
    } else {
      Local.setExtraCached(f.id, 'public', false);
      await setPublic(true, quiet: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(f);
      },
      child: GScaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              NavHeader(
                '친구 정보',
                trailing: Align(
                  alignment: Alignment.centerRight,
                  child: RoundBtn(
                    Icons.check_rounded,
                    onTap: () {
                      toast(context, '저장했어요');
                      Navigator.of(context).pop(f);
                    },
                  ),
                ),
              ),
              Expanded(
                child: ValueListenableBuilder(
                  valueListenable: Local.changed,
                  builder: (context, _, _) => FList(
                    safeBottom: true,
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                    children: [
                      // 사진 + 이름
                      Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.asset(
                              faceOf(f.face).asset,
                              width: 96,
                              height: 120,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        f.name,
                                        style: FT.title(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const AiBadge(),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  [
                                    f.relation,
                                    if (f.style != null) f.style!,
                                  ].join(' · '),
                                  style: FT.label(FC.muted),
                                ),
                                const SizedBox(height: 14),
                                MiniBtn('이름 고치기', onTap: editBasics),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _chipCard('heart', '관계', [
                        for (final r in relations)
                          FChip(
                            r,
                            selected: f.relation == r,
                            onTap: () {
                              setState(() => f.relation = r);
                              save({'relation': r});
                            },
                          ),
                      ]),
                      const SizedBox(height: 12),
                      _chipCard('face', '성별', [
                        for (final g in ['여자', '남자'])
                          FChip(
                            g,
                            selected: gender == g,
                            onTap: () async {
                              final was = x['public'] == true;
                              await Local.setExtra(f.id, 'gender', g);
                              if (was) {
                                Local.setExtraCached(f.id, 'public', false);
                                await setPublic(true, quiet: true);
                              }
                            },
                          ),
                      ]),
                      const SizedBox(height: 12),
                      _chipCard(
                        'sparkle',
                        '성격',
                        [
                          for (final v in f.personality)
                            FChip(
                              v,
                              onTap: () => pickChips(
                                '성격 2개',
                                personalities,
                                f.personality,
                                2,
                                'personality',
                              ),
                            ),
                        ],
                        trailing: TextAct(
                          '고치기',
                          onTap: () => pickChips(
                            '성격 2개',
                            personalities,
                            f.personality,
                            2,
                            'personality',
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _chipCard(
                        'palette',
                        '관심사',
                        [
                          for (final v in f.interests)
                            FChip(
                              v,
                              onTap: () => pickChips(
                                '관심사 3개까지',
                                interestsAll,
                                f.interests,
                                3,
                                'interests',
                              ),
                            ),
                        ],
                        trailing: TextAct(
                          '고치기',
                          onTap: () => pickChips(
                            '관심사 3개까지',
                            interestsAll,
                            f.interests,
                            3,
                            'interests',
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      FGroup(
                        children: [
                          ListRowTile(
                            'book',
                            '기억 노트',
                            onTap: () =>
                                Navigator.of(context)
                                    .push(slide(MemoryScreen(friend: f))),
                            trailing: _go('자세히 보기'),
                          ),
                          ListRowTile(
                            'document',
                            '행동 지침',
                            onTap: () =>
                                Navigator.of(context)
                                    .push(slide(GuidelineScreen(friend: f))),
                            trailing: _go(
                              (x['guideline'] ?? '').toString().isEmpty
                                  ? '추가하기'
                                  : '고치기',
                            ),
                          ),
                          ListRowTile(
                            'mic',
                            '목소리',
                            onTap: () =>
                                Navigator.of(context)
                                    .push(slide(VoiceScreen(friend: f))),
                            trailing: _go(
                              x['voice'] ?? '${gender == '남자' ? '남자' : '여자'} 1',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      FCard(
                        padding: const EdgeInsets.fromLTRB(16, 12, 12, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('친구 공개', style: FT.bodyM()),
                                      const SizedBox(height: 1),
                                      Text(
                                        x['public'] == true
                                            ? '공개 중이에요. 대화와 기억 노트는 안 보여요'
                                            : '한마디를 정하면 발견 탭에 공개할 수 있어요',
                                        style: FT.caption(),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch.adaptive(
                                  value: x['public'] == true,
                                  activeTrackColor: FC.accent,
                                  onChanged: publishing
                                      ? null
                                      : (v) {
                                          if (v && one.isEmpty) {
                                            toast(context, '먼저 공개 한마디를 정해 주세요');
                                            return;
                                          }
                                          setPublic(v);
                                        },
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: Lip(
                                onTap: editOneliner,
                                expand: true,
                                radius: 12,
                                color: FC.soft,
                                borderColor: null,
                                padding: const EdgeInsets.fromLTRB(
                                  14,
                                  11,
                                  12,
                                  11,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        one.isEmpty ? '공개 한마디' : one,
                                        style: FT.label(
                                          one.isEmpty ? FC.muted : FC.ink,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      one.isEmpty ? '정하기' : '고치기',
                                      style: FT
                                          .label(FC.ink2)
                                          .copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      FCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const CardTitle('pencil', '행동 묘사'),
                            const SizedBox(height: 12),
                            Seg(
                              options: const ['함께 보기', '대화만'],
                              value: f.showAction ? '함께 보기' : '대화만',
                              expand: true,
                              onChanged: (v) {
                                setState(() => f.showAction = v == '함께 보기');
                                save({'show_action': f.showAction});
                              },
                            ),
                            const SizedBox(height: 10),
                            Text.rich(
                              TextSpan(
                                style: FT.label(FC.ink),
                                children: [
                                  const TextSpan(text: '예: '),
                                  if (f.showAction)
                                    TextSpan(
                                      text: '책상에 턱을 괴며 ',
                                      style: FT.label(FC.muted),
                                    ),
                                  const TextSpan(text: '시험 공부 시작했어?'),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      FCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const CardTitle('wand', '답하는 방식'),
                            const SizedBox(height: 12),
                            Seg(
                              options: const ['안정적', '창의적', '예측불가'],
                              value: x['pattern'] ?? '안정적',
                              expand: true,
                              onChanged: (v) =>
                                  Local.setExtra(f.id, 'pattern', v),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      FCard(
                        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('지금 시간에 맞춰 이야기하기', style: FT.bodyM()),
                                  const SizedBox(height: 1),
                                  Text(
                                    '아침엔 "잘 잤어?", 밤엔 "얼른 자"처럼요',
                                    style: FT.caption(),
                                  ),
                                ],
                              ),
                            ),
                            Switch.adaptive(
                              value: f.realtime,
                              activeTrackColor: FC.accent,
                              onChanged: (v) {
                                setState(() => f.realtime = v);
                                save({'realtime': v});
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      const NoteBox(
                        '행동 지침과 답하는 방식은 친구의 답에 반영돼요. 목소리는 베타에서 아직 들을 수 없어요.',
                        sticker: 'bulb',
                      ),
                      const SizedBox(height: 22),
                      Center(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: remove,
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Text(
                              '${josa(f.name, '을', '를')} 보내기 (삭제)',
                              style: FT.label(FC.danger),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 행동 지침
class GuidelineScreen extends StatefulWidget {
  final Friend friend;
  const GuidelineScreen({super.key, required this.friend});
  @override
  State<GuidelineScreen> createState() => _GuidelineScreenState();
}

class _GuidelineScreenState extends State<GuidelineScreen> {
  late final c = TextEditingController(
    text: Local.extras(widget.friend.id)['guideline'] ?? '',
  );
  static const examples = [
    '고민을 말하면 끝까지 들어 줘',
    '같은 질문은 반복하지 마',
    '답은 두세 문장으로 짧게',
    '가끔 먼저 장난쳐 줘',
  ];

  void _addExample(String e) {
    final cur = c.text.trimRight();
    if (cur.contains(e)) return;
    final next = cur.isEmpty ? e : '$cur\n$e';
    if (next.length > 200) {
      toast(context, '200자를 넘어서 더 넣을 수 없어요');
      return;
    }
    setState(() {
      c.text = next;
      c.selection = TextSelection.collapsed(offset: next.length);
    });
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.friend;
    return GScaffold(
      body: SafeArea(
        child: Column(
          children: [
            const NavHeader('행동 지침'),
            Expanded(
              child: FList(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FaceAvatar(f.face, size: 36),
                      const SizedBox(width: 10),
                      Flexible(
                        child: BubbleBox(
                          maxWidth: 300,
                          child: Text(
                            '내가 지킬 말투와 행동을 짧게 적어 줘. 한 줄에 하나씩.',
                            style: FT.body(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    decoration: BoxDecoration(
                      color: FC.soft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Column(
                      children: [
                        TextField(
                          controller: c,
                          minLines: 6,
                          maxLines: 10,
                          maxLength: 200,
                          style: FT.body(),
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            counterText: '',
                            hintText: '예: 고민을 말하면 끝까지 들어 줘',
                            hintStyle: FT.body(FC.muted),
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            '${c.text.length}/200',
                            style: FT.caption(),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    '눌러서 넣기',
                    style: FT
                        .label(FC.ink2)
                        .copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 8,
                    children: [
                      for (final e in examples)
                        FChip('+ $e', onTap: () => _addExample(e)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const NoteBox(
                    '이용권을 쓰면 4배 더 길게 쓸 수 있어요. 이용권은 출시 때 열려요.',
                    sticker: 'ticket',
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: FButton(
                '저장',
                onTap: () async {
                  await Local.setExtra(f.id, 'guideline', c.text.trim());
                  if (context.mounted) Navigator.of(context).pop();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 목소리 고르기
class VoiceScreen extends StatelessWidget {
  final Friend friend;
  const VoiceScreen({super.key, required this.friend});
  @override
  Widget build(BuildContext context) {
    final x = Local.extras(friend.id);
    final g = x['gender'] ?? faceOf(friend.face).gender;
    return GScaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            NavHeader('${josa(friend.name, '의', '의')} 목소리'),
            Expanded(
              child: ValueListenableBuilder(
                valueListenable: Local.changed,
                builder: (context, _, _) {
                  final cur = Local.extras(friend.id)['voice'] ?? '$g 1';
                  return FList(
                    safeBottom: true,
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                    children: [
                      const NoteBox(
                        '목소리는 베타에서 아직 들을 수 없어요. 골라 두면 열릴 때 그대로 쓰여요.',
                        sticker: 'mic',
                      ),
                      for (final gg in [g, g == '여자' ? '남자' : '여자']) ...[
                        const SizedBox(height: 28),
                        SectionTitle('$gg 목소리'),
                        const SizedBox(height: 12),
                        FCard(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            children: [
                              for (var i = 1; i <= 5; i++) ...[
                                if (i > 1)
                                  const Divider(
                                    height: 1,
                                    thickness: 1,
                                    indent: 16,
                                    endIndent: 16,
                                    color: FC.line,
                                  ),
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => Local.setExtra(
                                    friend.id,
                                    'voice',
                                    '$gg $i',
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 13,
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          cur == '$gg $i'
                                              ? Ph.checkCircleFill
                                              : Ph.circle,
                                          color: cur == '$gg $i'
                                              ? FC.accent
                                              : const Color(0xFFD4D4D2),
                                          size: 22,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            '$gg $i',
                                            style: cur == '$gg $i'
                                                ? FT.bodyM()
                                                : FT.body(),
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () => soon(
                                            context,
                                            '미리 듣기',
                                            '목소리 미리 듣기는 베타에서 아직 열리지 않았어요.',
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Ph.speakerHigh,
                                                size: 15,
                                                color: FC.muted,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                '미리 듣기',
                                                style: FT.caption(),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 기억 노트: 위는 처음 이야기, 아래는 대화에서 기억한 것
class MemoryScreen extends StatefulWidget {
  final Friend friend;
  const MemoryScreen({super.key, required this.friend});
  @override
  State<MemoryScreen> createState() => _MemoryScreenState();
}

class _MemoryScreenState extends State<MemoryScreen> {
  List<Memory>? items;
  late final String original = widget.friend.firstStory;
  String chip = '';
  String me = '너';

  @override
  void initState() {
    super.initState();
    Track.event('memory_open');
    Repo.i.me().then((m) => me = (m?['nickname'] as String?) ?? '너');
    load();
  }

  Future<void> setStory(String r) async {
    setState(() => widget.friend.firstStory = r);
    await Repo.i.updateFriend(widget.friend.id, {'first_story': r});
  }

  Future<void> load() async {
    final r = await Repo.i.memories(widget.friend.id);
    if (mounted) setState(() => items = r);
  }

  Future<String?> _edit(String title, String initial, {int max = 80}) async {
    final c = TextEditingController(text: initial);
    return showFSheet<String>(
      context,
      title: title,
      sticker: 'pencil',
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          8,
          24,
          16 + MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: c,
              autofocus: true,
              maxLength: max,
              maxLines: max > 80 ? 6 : 2,
              minLines: 1,
              style: FT.body(),
              decoration: fDeco(),
            ),
            const SizedBox(height: 12),
            FButton('저장', onTap: () => Navigator.pop(ctx, c.text.trim())),
          ],
        ),
      ),
    );
  }

  Future<void> add() async {
    String cat = 'asked';
    final c = TextEditingController();
    final ok = await showFSheet<bool>(
      context,
      title: '직접 적어 두기',
      sticker: 'book',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            8,
            24,
            16 + MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 10,
                children: [
                  for (final e in memoryCategories.entries)
                    FChip(
                      e.value,
                      selected: e.key == cat,
                      onTap: () => set(() => cat = e.key),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: c,
                autofocus: true,
                maxLength: 80,
                style: FT.body(),
                decoration: fDeco(hint: '예: 생일은 3월 2일'),
              ),
              const SizedBox(height: 12),
              FButton('적어 두기', onTap: () => Navigator.pop(ctx, true)),
            ],
          ),
        ),
      ),
    );
    if (ok != true || c.text.trim().isEmpty) return;
    await Repo.i.addMemory(widget.friend.id, cat, c.text.trim());
    Track.event('memory_edit', {'op': 'add'});
    load();
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.friend;
    final list = items;
    return GScaffold(
      body: SafeArea(
        child: Column(
          children: [
            NavHeader('${josa(f.name, '의', '의')} 기억 노트'),
            Expanded(
              child: list == null
                  ? const Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: FC.ink,
                      ),
                    )
                  : FList(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                      children: [
                        FCard(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CardTitle(
                                'book',
                                '처음 이야기',
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    TextAct(
                                      '복원',
                                      onTap: () async {
                                        if (f.firstStory == original) {
                                          toast(context, '처음 그대로예요');
                                          return;
                                        }
                                        await setStory(original);
                                        if (context.mounted) {
                                          toast(context, '이 화면을 열었을 때로 되돌렸어요');
                                        }
                                      },
                                    ),
                                    const SizedBox(width: 6),
                                    TextAct(
                                      '고치기',
                                      onTap: () async {
                                        final r = await _edit(
                                          '처음 이야기',
                                          f.firstStory,
                                          max: 500,
                                        );
                                        if (r == null) return;
                                        await setStory(r);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: FC.soft,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  f.firstStory.isEmpty
                                      ? '아직 비어 있어요. 둘이 어떻게 알게 됐는지 적어 주면 ${josa(f.name, '이', '가')} 기억해요.'
                                      : f.firstStory,
                                  style: FT.body(
                                    f.firstStory.isEmpty ? FC.muted : FC.ink,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 6,
                                runSpacing: 8,
                                children: [
                                  for (final k in storyPresets.keys.where(
                                    (k) => k != '직접 쓰기',
                                  ))
                                    FChip(
                                      k,
                                      selected: chip == k,
                                      onTap: () => setState(() => chip = k),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              MiniBtn(
                                '고른 이야기로 다시 쓰기',
                                expand: true,
                                onTap: () async {
                                  if (chip.isEmpty) {
                                    toast(context, '이야기 칩을 먼저 골라 주세요');
                                    return;
                                  }
                                  await setStory(
                                    fillStory(storyPresets[chip]!, f.name, me),
                                  );
                                  Track.event('memory_edit', {
                                    'op': 'story_rewrite',
                                  });
                                },
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '이용권을 쓰면 4배 더 길게',
                                      style: FT.caption(),
                                    ),
                                  ),
                                  Text(
                                    '${f.firstStory.length}/500',
                                    style: FT.caption(),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 32),
                        const SectionTitle('대화에서 기억한 것'),
                        const SizedBox(height: 4),
                        Text(
                          '틀린 건 고치거나 지울 수 있어요. ${josa(f.name, '은', '는')} 여기 적힌 대로 기억해요.',
                          style: FT.caption(FC.ink2),
                        ),
                        const SizedBox(height: 16),
                        if (list.isEmpty)
                          const EmptyNote(
                            '아직 기억한 게 없어요',
                            '대화하다 보면 좋아하는 것, 요즘 일, 약속이 여기에 쌓여요.',
                            sticker: 'book',
                          ),
                        for (final e in memoryCategories.entries)
                          if (list.any((m) => m.category == e.key)) ...[
                            Text(e.value, style: FT.label(FC.muted)),
                            const SizedBox(height: 4),
                            for (final m in list.where(
                              (m) => m.category == e.key,
                            ))
                              Container(
                                decoration: const BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: FC.line,
                                      width: 1,
                                    ),
                                  ),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(m.body, style: FT.body()),
                                    ),
                                    GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () async {
                                        final r = await _edit('고치기', m.body);
                                        if (r == null || r.isEmpty) return;
                                        await Repo.i.updateMemory(m.id, r);
                                        Track.event('memory_edit', {
                                          'op': 'edit',
                                        });
                                        load();
                                      },
                                      child: const Padding(
                                        padding: EdgeInsets.all(8),
                                        child: Icon(
                                          Ph.pencilSimple,
                                          size: 16,
                                          color: FC.muted,
                                        ),
                                      ),
                                    ),
                                    GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () async {
                                        await Repo.i.deleteMemory(m.id);
                                        Track.event('memory_edit', {
                                          'op': 'delete',
                                        });
                                        load();
                                      },
                                      child: const Padding(
                                        padding: EdgeInsets.all(8),
                                        child: Icon(
                                          Ph.x,
                                          size: 16,
                                          color: FC.muted,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 20),
                          ],
                      ],
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: FButton('직접 적어 두기', secondary: true, onTap: add),
            ),
          ],
        ),
      ),
    );
  }
}
