import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../data/catalog.dart';
import '../data/local.dart';
import '../data/models.dart';
import '../data/repo.dart';
import '../data/track.dart';
import '../main.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'create.dart';
import 'friend_info.dart';
import 'onboarding.dart';
import 'pass.dart';
import 'shell.dart';

// ---------- 어디서나 쓰는 것: 코인 표시, 내 사진, 사진·이름 바꾸기 ----------

/// 화면 위 코인 표시. 누르면 상점.
class CoinHud extends StatelessWidget {
  final bool link;
  const CoinHud({super.key, this.link = true});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: Local.changed,
        builder: (context, _, _) => Pressable(
          onTap: link ? () => Navigator.of(context).push(slide(const StoreScreen())) : null,
          child: Container(
            height: 32,
            padding: const EdgeInsets.fromLTRB(8, 0, 12, 0),
            decoration: BoxDecoration(color: FC.soft, borderRadius: BorderRadius.circular(999)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Ph.coinVerticalFill, size: 18, color: FC.lemon),
              const SizedBox(width: 4),
              Text(comma(Local.coins), style: FT.label(FC.ink).copyWith(fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      );
}

class CoinPill extends StatelessWidget {
  final int n;
  const CoinPill(this.n, {super.key});
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Ph.coinVerticalFill, size: 16, color: FC.lemon),
        const SizedBox(width: 3),
        Text(comma(n), style: FT.label(FC.ink).copyWith(fontWeight: FontWeight.w600)),
      ]);
}

/// 내 프로필 사진. 올린 사진이 없으면 이름 첫 글자.
class MyAvatar extends StatelessWidget {
  final String name;
  final double size;
  const MyAvatar({super.key, required this.name, this.size = 48});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: Local.changed,
        builder: (context, _, _) {
          final a = Local.avatar;
          return ClipOval(
            child: SizedBox(
              width: size,
              height: size,
              child: a != null
                  ? Image.memory(a, fit: BoxFit.cover, gaplessPlayback: true)
                  : ColoredBox(
                      color: const Color(0xFFEDEDEB),
                      child: Center(
                        child: Text(name.isEmpty ? '?' : name.characters.first, style: FT.sub(FC.ink2).copyWith(fontSize: size * 0.40, height: 1.2)),
                      ),
                    ),
            ),
          );
        },
      );
}

/// 프로필 사진 고르기. 사진은 본인만 읽을 수 있는 저장소에 올라간다.
Future<void> pickAvatar(BuildContext context) async {
  final has = Local.avatar != null;
  final act = await showFSheet<String>(context,
      title: '프로필 사진',
      sticker: 'camera',
      builder: (ctx) => Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('앨범에서 한 장을 골라 주세요. 올린 사진은 나만 볼 수 있어요.', style: FT.label(FC.ink2), textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FButton('앨범에서 고르기', sticker: 'polaroid', onTap: () => Navigator.pop(ctx, 'pick')),
              if (has) ...[
                const SizedBox(height: 10),
                FButton('기본 그림으로 되돌리기', secondary: true, onTap: () => Navigator.pop(ctx, 'remove')),
              ],
            ]),
          ));
  if (act == null || !context.mounted) return;
  if (act == 'remove') {
    try {
      await Local.removeAvatar();
      if (context.mounted) toast(context, '기본 그림으로 되돌렸어요');
    } catch (_) {
      if (context.mounted) toast(context, '되돌리지 못했어요. 인터넷 연결을 확인해 주세요.');
    }
    return;
  }
  try {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 720, maxHeight: 720, imageQuality: 85);
    if (x == null) return;
    final bytes = await x.readAsBytes();
    if (bytes.lengthInBytes > 2 * 1024 * 1024) {
      if (context.mounted) toast(context, '사진이 너무 커요. 다른 사진을 골라 주세요.');
      return;
    }
    final p = x.path.toLowerCase();
    final type = p.endsWith('.png') ? 'image/png' : (p.endsWith('.webp') ? 'image/webp' : 'image/jpeg');
    await Local.setAvatar(bytes, contentType: type);
    Track.event('avatar_set');
    if (context.mounted) toast(context, '프로필 사진을 바꿨어요');
  } catch (e) {
    debugPrint('pickAvatar: $e');
    if (context.mounted) toast(context, '사진을 올리지 못했어요. 잠시 뒤에 다시 해 주세요.');
  }
}

/// 내 이름 바꾸기. 바뀌면 새 이름을 돌려준다.
Future<String?> editMyName(BuildContext context, String current) async {
  final c = TextEditingController(text: current);
  final r = await showFSheet<String>(context,
      title: '내 이름 바꾸기',
      sticker: 'pencil',
      builder: (ctx) => Padding(
            padding: EdgeInsets.fromLTRB(24, 4, 24, 16 + MediaQuery.of(ctx).viewInsets.bottom),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('친구들이 대화에서 이 이름으로 불러요. 12자까지 쓸 수 있어요.', style: FT.label(FC.ink2), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FField(controller: c, hint: '이름', max: 12),
              const SizedBox(height: 12),
              FButton('저장', onTap: () => Navigator.pop(ctx, c.text.trim())),
            ]),
          ));
  if (r == null || r.isEmpty || r == current) return null;
  try {
    await Repo.i.saveMe(r);
    Track.event('name_change');
    if (context.mounted) toast(context, '이제 ${josa(r, '이라고', '라고')} 부를게요');
    return r;
  } catch (_) {
    if (context.mounted) toast(context, '저장하지 못했어요. 인터넷 연결을 확인해 주세요.');
    return null;
  }
}

/// 전체 탭: 내 프로필 카드, 플러스 카드, 친구 정보·친구 만들기, 출석체크부터 로그아웃까지
class AllScreen extends StatefulWidget {
  const AllScreen({super.key});
  @override
  State<AllScreen> createState() => _AllScreenState();
}

class _AllScreenState extends State<AllScreen> {
  String nickname = '';
  List<Friend> friends = [];

  @override
  void initState() {
    super.initState();
    load();
    shellTab.addListener(_onTab);
  }

  @override
  void dispose() {
    shellTab.removeListener(_onTab);
    super.dispose();
  }

  void _onTab() {
    if (shellTab.value == 4) load();
  }

  Future<void> load() async {
    try {
      final me = await Repo.i.me();
      final fl = await Repo.i.friends();
      if (!mounted) return;
      setState(() {
        nickname = (me?['nickname'] as String?) ?? '';
        friends = fl;
      });
    } catch (_) {}
  }

  Future<void> openFriendInfo() async {
    if (friends.isEmpty) await load();
    if (!mounted) return;
    if (friends.isEmpty) {
      toast(context, '아직 친구가 없어요.');
      return;
    }
    final f = friends.length == 1
        ? friends.first
        : await showFSheet<Friend>(context,
            title: '어떤 친구를 볼까요?',
            sticker: 'face',
            builder: (ctx) => ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(24, 0, 24, 12), children: [
                  for (final x in friends)
                    PickRow(
                      leading: FaceAvatar(x.face, size: 44),
                      title: x.name,
                      sub: x.relation,
                      trailing: const Icon(Ph.caretRight, size: 16, color: FC.muted),
                      onTap: () => Navigator.pop(ctx, x),
                    ),
                ]));
    if (f == null || !mounted) return;
    await Navigator.of(context).push(slide(FriendInfoScreen(friend: f)));
    load();
  }

  Future<void> logout() async {
    final yes = await confirm(context, '로그아웃할까요?',
        '베타는 로그인 없이 이 기기에 계정을 만들어 써요. 로그아웃하면 지금 친구와 대화를 다시 불러올 수 없어요.', ok: '로그아웃', danger: true);
    if (!yes) return;
    Track.event('logout');
    await Supabase.instance.client.auth.signOut();
    await Local.clearAll();
    if (mounted) restartApp(context);
  }

  Future<void> _openProfile() async {
    await Navigator.of(context).push(slide(const ProfileScreen()));
    load();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(children: [
        const TabHeader('전체', actions: [CoinHud()]),
        Expanded(
          child: FadeTop(
              child: RefreshIndicator(color: FC.ink, backgroundColor: FC.card,
            onRefresh: load,
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 10, 20, 28), children: [
              // 내 프로필 줄
              Pressable(
                onTap: _openProfile,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: ValueListenableBuilder(
                    valueListenable: Local.changed,
                    builder: (context, _, _) => Row(children: [
                      MyAvatar(name: nickname, size: 60),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(nickname.isEmpty ? '내 프로필' : nickname, style: FT.sub(), maxLines: 1, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 2),
                          Text(Local.handle.isEmpty ? '사진과 이름 바꾸기' : '@${Local.handle}', style: FT.label(FC.muted)),
                        ]),
                      ),
                      const Icon(Ph.caretRight, size: 18, color: FC.muted),
                    ]),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // 플러스 카드
              _PlusCard(
                title: 'Feeler 플러스',
                lines: const ['친구 최대 15명', '더 좋은 AI 모델로 대화', '매달 코인 1,000개'],
                onTap: () => Navigator.of(context).push(slide(const StoreScreen())),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: _Tile(sticker: 'face', label: '친구 정보', sub: '성격·기억 노트', onTap: openFriendInfo)),
                const SizedBox(width: 10),
                Expanded(
                  child: _Tile(
                    sticker: 'wand',
                    label: '친구 만들기',
                    sub: '지금 ${friends.length}/5명',
                    onTap: () {
                      if (friends.length >= 5) {
                        toast(context, '베타에서는 친구를 5명까지 만들 수 있어요.');
                      } else {
                        startCreate(context);
                      }
                    },
                  ),
                ),
              ]),
              const SizedBox(height: 20),
              FGroup(children: [
                ValueListenableBuilder(
                  valueListenable: Local.changed,
                  builder: (_, _, _) => ListRowTile('calendar', '매일 출석체크',
                      onTap: () => showAttendance(context),
                      trailing: Local.checkedToday ? Text('오늘 완료', style: FT.label(FC.muted)) : const Ribbon('받기')),
                ),
                ListRowTile('megaphone', '광고 보고 코인 받기', soon: true, onTap: () => showAdReward(context)),
                ValueListenableBuilder(
                  valueListenable: Local.changed,
                  builder: (_, _, _) => ListRowTile('bag', '상점', onTap: () => Navigator.of(context).push(slide(const StoreScreen())), trailing: CoinPill(Local.coins)),
                ),
              ]),
              const SizedBox(height: 12),
              FGroup(children: [
                ListRowTile('bubble', '오픈채팅방',
                    soon: true, onTap: () => soon(context, '오픈채팅방', '베타 참여자끼리 이야기하는 오픈채팅방을 준비하고 있어요. 열리면 여기서 바로 들어갈 수 있어요.')),
                ListRowTile('bulb', '내 아이디어 보내기', onTap: () => showIdea(context)),
                ListRowTile('receipt', '코인·통화 내역', onTap: () => Navigator.of(context).push(slide(const LedgerScreen()))),
                ListRowTile('gear', '계정 정보 및 설정', onTap: () async {
                  await Navigator.of(context).push(slide(const SettingsScreen()));
                  load();
                }),
                ListRowTile('exit', '로그아웃', onTap: logout, trailing: const SizedBox()),
              ]),
              const SizedBox(height: 20),
              Center(child: Text('$appVersionLabel · 모든 친구는 AI로 만든 가상 인물이에요', style: FT.caption(), textAlign: TextAlign.center)),
            ]),
          )),
        ),
      ]),
    );
  }
}

/// 검정 구독 카드(전체 탭, 상점)
class _PlusCard extends StatelessWidget {
  final String title;
  final List<String> lines;
  final VoidCallback onTap;
  const _PlusCard({required this.title, required this.lines, required this.onTap});
  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: FC.ink, borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: FT.sub(FC.onAccent)),
            const SizedBox(height: 10),
            for (final t in lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(children: [
                  const Icon(Ph.check, size: 14, color: Colors.white70),
                  const SizedBox(width: 8),
                  Text(t, style: FT.label(Colors.white.withValues(alpha: 0.82))),
                ]),
              ),
            const SizedBox(height: 14),
            Container(
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: Text('구독 살펴보기', style: FT.bodyM()),
            ),
          ]),
        ),
      );
}

class _Tile extends StatelessWidget {
  final String sticker;
  final String label;
  final String sub;
  final VoidCallback onTap;
  const _Tile({required this.sticker, required this.label, required this.sub, required this.onTap});
  @override
  Widget build(BuildContext context) => Lip(
        onTap: onTap,
        color: FC.soft,
        borderColor: null,
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: FT.bodyM(), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 2),
              Text(sub, style: FT.caption(FC.ink2), maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
          Icon(icOf(sticker), size: 22, color: FC.ink),
        ]),
      );
}

// ---------- 출석체크 ----------
Future<void> showAttendance(BuildContext context) => showFSheet(context,
    title: '매일 출석체크',
    builder: (ctx) => StatefulBuilder(builder: (ctx, set) {
          final done = Local.checkedToday;
          final s = Local.streak;
          final filled = done ? ((s - 1) % 7) + 1 : s % 7;

          Widget day(int d, {int flex = 1}) {
            final got = d <= filled;
            final next = !done && d == filled + 1;
            return Expanded(
              flex: flex,
              child: Container(
                height: 76,
                decoration: BoxDecoration(
                  color: got ? FC.accent : FC.card,
                  borderRadius: BorderRadius.circular(12),
                  border: got ? null : Border.all(color: next ? FC.accent : FC.line, width: next ? 1.5 : 1),
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text('$d일째', style: FT.caption(got ? Colors.white70 : FC.muted)),
                  const SizedBox(height: 6),
                  got
                      ? const Icon(Ph.checkBold, color: Colors.white, size: 18)
                      : Text('+${Local.rewardFor(d)}', style: FT.heading(next ? FC.accentInk : FC.ink2)),
                ]),
              ),
            );
          }

          return Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(done ? '오늘 출석 완료. $s일 연속이에요' : '들어오기만 해도 코인을 받아요', style: FT.label(FC.ink2)),
              const SizedBox(height: 20),
              Row(children: [day(1), const SizedBox(width: 8), day(2), const SizedBox(width: 8), day(3), const SizedBox(width: 8), day(4)]),
              const SizedBox(height: 8),
              Row(children: [day(5), const SizedBox(width: 8), day(6), const SizedBox(width: 8), day(7, flex: 2)]),
              const SizedBox(height: 24),
              FButton(done ? '내일 또 와요' : '출석하고 코인 받기',
                  onTap: done
                      ? null
                      : () async {
                          try {
                            final r = await Local.checkIn();
                            Track.event('checkin', {'reward': r});
                            set(() {});
                            if (ctx.mounted) toast(ctx, r > 0 ? '코인 $r개를 받았어요' : '오늘은 이미 출석했어요');
                          } catch (_) {
                            if (ctx.mounted) toast(ctx, '출석체크를 하지 못했어요. 인터넷 연결을 확인해 주세요.');
                          }
                        }),
            ]),
          );
        }));

Future<void> showAdReward(BuildContext context) =>
    soon(context, '광고 보고 코인 받기', '짧은 광고를 보면 코인을 주는 기능이에요. 베타에서는 광고를 붙이지 않아서 아직 열리지 않았어요. 출석체크로 코인을 받을 수 있어요.');

Future<void> showIdea(BuildContext context) async {
  final c = TextEditingController();
  final r = await showFSheet<String>(context,
      title: '내 아이디어 보내기',
      sticker: 'bulb',
      builder: (ctx) => Padding(
            padding: EdgeInsets.fromLTRB(24, 4, 24, 16 + MediaQuery.of(ctx).viewInsets.bottom),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('있으면 좋겠는 기능, 불편한 점을 적어 주세요. 이름이나 연락처는 적지 말아 주세요.', style: FT.label(FC.ink2), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              TextField(
                controller: c,
                autofocus: true,
                maxLength: 300,
                minLines: 4,
                maxLines: 6,
                style: FT.body(),
                decoration: fDeco(),
              ),
              const SizedBox(height: 10),
              FButton('보내기', onTap: () => Navigator.pop(ctx, c.text.trim())),
            ]),
          ));
  if (r == null || r.isEmpty) return;
  try {
    await Repo.i.addIdea(r);
    Track.event('idea');
    if (context.mounted) toast(context, '고마워요! 잘 받았어요.');
  } catch (_) {
    if (context.mounted) toast(context, '보내지 못했어요. 잠시 뒤에 다시 해 주세요.');
  }
}

/// 잔액(상점, 내역 맨 위)
class _Balance extends StatelessWidget {
  const _Balance();
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 12, 0, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('내 코인', style: FT.label(FC.muted)),
          const SizedBox(height: 4),
          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Text(comma(Local.coins), style: FT.display().copyWith(fontSize: 34, height: 1.2)),
            const SizedBox(width: 6),
            const Icon(Ph.coinVerticalFill, size: 24, color: FC.lemon),
          ]),
        ]),
      );
}

// ---------- 코인·통화 내역 ----------
class LedgerScreen extends StatelessWidget {
  const LedgerScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final l = Local.ledger;
    return GScaffold(
      body: SafeArea(bottom: false, 
        child: Column(children: [
          const NavHeader('코인·통화 내역'),
          Expanded(
            child: FList(safeBottom: true, padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), children: [
              const _Balance(),
              const SizedBox(height: 22),
              const SectionTitle('코인 내역'),
              const SizedBox(height: 10),
              if (l.isEmpty)
                const EmptyNote('아직 내역이 없어요', '출석체크로 코인을 받거나 대화에 코인을 쓰면 여기에 남아요.', sticker: 'receipt')
              else
                FCard(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(children: [
                    for (var i = 0; i < l.length; i++) ...[
                      if (i > 0) const Divider(height: 1, thickness: 1, indent: 16, endIndent: 16, color: FC.line),
                      Builder(builder: (_) {
                        final e = l[i];
                        final t = DateTime.parse(e['at']).toLocal();
                        final n = e['n'] as int;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                          child: Row(children: [
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('${e['why']}', style: FT.body()),
                                const SizedBox(height: 1),
                                Text('${t.month}월 ${t.day}일 ${t.hour}:${t.minute.toString().padLeft(2, '0')}', style: FT.caption()),
                              ]),
                            ),
                            Text(n > 0 ? '+${comma(n)}' : comma(n), style: FT.heading(n > 0 ? FC.ink : FC.muted)),
                          ]),
                        );
                      }),
                    ],
                  ]),
                ),
              const SizedBox(height: 28),
              const SectionTitle('통화 내역'),
              const SizedBox(height: 8),
              Text('베타에서는 음성 통화가 아직 열리지 않았어요.', style: FT.label(FC.muted)),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ---------- 상점 ----------
class StoreScreen extends StatelessWidget {
  const StoreScreen({super.key});

  Future<void> _interest(BuildContext context, String plan) async {
    Track.event('price_click', {'plan': plan});
    try {
      await Repo.i.passInterest(plan);
    } catch (_) {}
    if (!context.mounted) return;
    await showFSheet(context,
        title: '아직 결제를 받지 않아요',
        sticker: 'lock',
        builder: (ctx) => Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('베타 기간이라 결제는 출시 때 열려요.\n관심 가져 주셔서 고마워요.', style: FT.body(FC.ink2), textAlign: TextAlign.center),
                const SizedBox(height: 20),
                FButton('확인', onTap: () => Navigator.pop(ctx)),
              ]),
            ));
  }

  @override
  Widget build(BuildContext context) {
    Track.event('store_view');
    Widget h(String t, String sticker) => Padding(padding: const EdgeInsets.fromLTRB(0, 30, 0, 12), child: SectionTitle(t));
    const packs = ['250', '1,200', '2,500', '5,000', '9,000', '20,000'];
    return GScaffold(
      body: SafeArea(bottom: false, 
        child: Column(children: [
          const NavHeader('상점'),
          Expanded(
            child: ValueListenableBuilder(
              valueListenable: Local.changed,
              builder: (context, _, _) => FList(safeBottom: true, padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), children: [
                const _Balance(),
                h('구독', 'crown'),
                _PlusCard(
                  title: 'Feeler 패스',
                  lines: const ['친구 최대 15명', '매달 코인 1,000개', '음성 통화 한 달 30분', '메시지 600자까지', '기억 노트·행동 지침 4배 길게'],
                  onTap: () => Navigator.of(context).push(slide(const PassScreen())),
                ),
                h('무제한 이용권', 'ticket'),
                Row(children: [
                  for (final (t, sub, id, st) in [('24시간 Plus 챗', '하루 동안 무제한', 'unlimited_plus', 'flame'), ('24시간 Ultra 챗', '가장 좋은 모델로', 'unlimited_ultra', 'sparkle')]) ...[
                    Expanded(
                      child: Lip(
                        onTap: () => _interest(context, id),
                        padding: const EdgeInsets.all(16),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Icon(icOf(st), size: 22, color: FC.ink),
                          const SizedBox(height: 12),
                          Text(t, style: FT.bodyM(), maxLines: 1, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 1),
                          Text(sub, style: FT.caption(), maxLines: 1, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 12),
                          const _PriceTag(),
                        ]),
                      ),
                    ),
                    if (id == 'unlimited_plus') const SizedBox(width: 10),
                  ],
                ]),
                h('코인 충전', 'coins3'),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.05,
                  children: [
                    for (final q in packs)
                      Lip(
                        onTap: () => _interest(context, 'coin_$q'),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Ph.coinVerticalFill, size: 16, color: FC.lemon),
                            const SizedBox(width: 4),
                            Text(q, style: FT.sub()),
                          ]),
                          const SizedBox(height: 6),
                          const _PriceTag(),
                        ]),
                      ),
                  ],
                ),
                h('무료 코인 받기', 'gift'),
                FGroup(children: [
                  ListRowTile('calendar', '매일 출석체크', onTap: () => showAttendance(context)),
                  ListRowTile('megaphone', '광고 보고 코인 받기', soon: true, onTap: () => showAdReward(context)),
                ]),
                const SizedBox(height: 16),
                const NoteBox('베타 기간에는 결제를 받지 않아요. 가격을 누르면 관심만 기록돼요.'),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

class _PriceTag extends StatelessWidget {
  const _PriceTag();
  @override
  Widget build(BuildContext context) => Text('가격 미정', style: FT.caption(FC.muted));
}

// ---------- 내 프로필 ----------
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String nickname = '';
  List<Friend> friends = [];
  List<FeedPost> posts = [];
  String tab = '속마음';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final me = await Repo.i.me();
      final fl = await Repo.i.friends();
      final p = await Repo.i.posts();
      if (mounted) {
        setState(() {
          nickname = (me?['nickname'] as String?) ?? '';
          friends = fl;
          posts = p;
        });
      }
    } catch (_) {}
  }

  Future<void> rename() async {
    final r = await editMyName(context, nickname);
    if (r != null && mounted) setState(() => nickname = r);
  }

  Future<void> editHandle() async {
    final c = TextEditingController(text: Local.handle);
    final r = await showFSheet<String>(context,
        title: 'ID 만들기',
        sticker: 'key',
        builder: (ctx) => Padding(
              padding: EdgeInsets.fromLTRB(24, 4, 24, 16 + MediaQuery.of(ctx).viewInsets.bottom),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('영문 소문자, 숫자, 밑줄(_)로 4~16자', style: FT.label(FC.ink2)),
                const SizedBox(height: 12),
                FField(controller: c, hint: '예: honey_01', max: 16),
                const SizedBox(height: 12),
                FButton('저장', onTap: () => Navigator.pop(ctx, c.text.trim())),
              ]),
            ));
    if (r == null) return;
    if (!RegExp(r'^[a-z0-9_]{4,16}$').hasMatch(r)) {
      if (mounted) toast(context, '영문 소문자, 숫자, 밑줄로 4~16자를 써 주세요.');
      return;
    }
    try {
      await Local.setHandle(r);
    } catch (e) {
      if (mounted) toast(context, e == 'taken' ? '이미 누가 쓰고 있는 ID예요.' : '저장하지 못했어요.');
    }
  }

  Future<void> editChips() async {
    const mbtis = ['ISTJ', 'ISFJ', 'INFJ', 'INTJ', 'ISTP', 'ISFP', 'INFP', 'INTP', 'ESTP', 'ESFP', 'ENFP', 'ENTP', 'ESTJ', 'ESFJ', 'ENFJ', 'ENTJ'];
    var m = Local.mbti;
    final ints = [...Local.myInterests];
    final ok = await showFSheet<bool>(context,
        title: '나를 소개하는 칩',
        sticker: 'palette',
        builder: (ctx) => StatefulBuilder(
              builder: (ctx, set) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('MBTI', style: FT.bodyM()),
                  const SizedBox(height: 8),
                  Wrap(spacing: 6, runSpacing: 8, children: [for (final x in mbtis) FChip(x, selected: m == x, onTap: () => set(() => m = m == x ? '' : x))]),
                  const SizedBox(height: 16),
                  Text('관심사 (3개까지)', style: FT.bodyM()),
                  const SizedBox(height: 8),
                  Wrap(spacing: 6, runSpacing: 8, children: [
                    for (final x in interestsAll)
                      FChip(x, selected: ints.contains(x), onTap: () => set(() {
                            if (ints.contains(x)) {
                              ints.remove(x);
                            } else {
                              if (ints.length >= 3) ints.removeAt(0);
                              ints.add(x);
                            }
                          })),
                  ]),
                  const SizedBox(height: 20),
                  FButton('저장', onTap: () => Navigator.pop(ctx, true)),
                ]),
              ),
            ));
    if (ok != true) return;
    try {
      await Local.setMbti(m);
      await Local.setMyInterests(ints);
    } catch (_) {
      if (mounted) toast(context, '저장하지 못했어요.');
    }
  }

  Widget _act(String sticker, String label, VoidCallback onTap) => Expanded(child: MiniBtn(label, expand: true, onTap: onTap));

  @override
  Widget build(BuildContext context) {
    return GScaffold(
      body: SafeArea(bottom: false, 
        child: Column(children: [
          NavHeader('내 프로필',
              trailing: Align(
                alignment: Alignment.centerRight,
                child: RoundBtn(Icons.settings_rounded, sticker: 'gear', onTap: () async {
                  await Navigator.of(context).push(slide(const SettingsScreen()));
                  load();
                }),
              )),
          Expanded(
            child: ValueListenableBuilder(
              valueListenable: Local.changed,
              builder: (context, _, _) => FList(safeBottom: true, padding: const EdgeInsets.fromLTRB(20, 16, 20, 28), children: [
                Column(children: [
                  GestureDetector(
                    onTap: () => pickAvatar(context),
                    child: Stack(clipBehavior: Clip.none, children: [
                      MyAvatar(name: nickname, size: 96),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(color: FC.card, shape: BoxShape.circle, border: Border.all(color: FC.line, width: 1)),
                          child: const Icon(Ph.camera, size: 17, color: FC.ink),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 14),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: rename,
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const SizedBox(width: 22),
                      Flexible(child: Text(nickname, style: FT.title(), maxLines: 1, overflow: TextOverflow.ellipsis)),
                      const SizedBox(width: 6),
                      const Icon(Ph.pencilSimple, size: 16, color: FC.muted),
                    ]),
                  ),
                  if (Local.handle.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text('@${Local.handle}', style: FT.label(FC.muted))),
                  const SizedBox(height: 20),
                  IntrinsicHeight(
                    child: Row(children: [
                      for (final (i, n, l) in [(0, '${friends.length}', '친구'), (1, '0', '팔로워'), (2, '${Local.follows.length}', '팔로잉')]) ...[
                        if (i > 0) const VerticalDivider(width: 1, thickness: 1, indent: 6, endIndent: 6, color: FC.line),
                        Expanded(child: Column(children: [Text(n, style: FT.sub()), const SizedBox(height: 2), Text(l, style: FT.caption())])),
                      ],
                    ]),
                  ),
                  const SizedBox(height: 20),
                  Row(children: [
                    _act('camera', '사진 바꾸기', () => pickAvatar(context)),
                    const SizedBox(width: 8),
                    _act('pencil', '이름 바꾸기', rename),
                    const SizedBox(width: 8),
                    _act('key', Local.handle.isEmpty ? 'ID 만들기' : 'ID 바꾸기', editHandle),
                  ]),
                ]),
                const SizedBox(height: 32),
                const SectionTitle('나를 소개하는 칩'),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  if (Local.mbti.isNotEmpty) FChip(Local.mbti, onTap: editChips),
                  for (final x in Local.myInterests) FChip(x, onTap: editChips),
                  FChip('+ 칩 고르기', onTap: editChips),
                ]),
                const SizedBox(height: 28),
                Seg(options: const ['속마음', '친구'], value: tab, expand: true, onChanged: (v) => setState(() => tab = v)),
                const SizedBox(height: 14),
                if (tab == '속마음')
                  if (posts.isEmpty)
                    EmptyNote('아직 속마음이 없어요', '매일 밤 지금까지 나눈 대화로 친구가 질문을 보내요. 답하면 여기에 쌓여요.',
                        sticker: 'diary',
                        action: FButton('피드에서 답하러 가기', onTap: () {
                          Navigator.of(context).pop();
                          shellTab.value = 3;
                        }))
                  else
                    for (final p in posts) ...[
                      FCard(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          if (p.question != null) Text(p.question!, style: FT.label(FC.lilacLip)),
                          const SizedBox(height: 4),
                          Text(p.body, style: FT.body()),
                          const SizedBox(height: 6),
                          Text('${p.createdAt.month}월 ${p.createdAt.day}일 · 친구 반응 ${p.reactions.length}', style: FT.caption()),
                        ]),
                      ),
                      const SizedBox(height: 10),
                    ]
                else
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.72,
                    children: [
                      for (final f in friends)
                        Pressable(
                          onTap: () => Navigator.of(context).push(slide(FriendInfoScreen(friend: f))),
                          child: Column(children: [
                            Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.asset(faceOf(f.face).asset, fit: BoxFit.cover, width: double.infinity, height: double.infinity))),
                            const SizedBox(height: 8),
                            Text(f.name, style: FT.label(FC.ink).copyWith(fontWeight: FontWeight.w600)),
                          ]),
                        ),
                    ],
                  ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

// ---------- 설정 ----------
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String nickname = '';

  @override
  void initState() {
    super.initState();
    Repo.i.me().then((me) => mounted ? setState(() => nickname = (me?['nickname'] as String?) ?? '') : null);
  }

  String get invite => 'FEEL-${Repo.i.uid.replaceAll('-', '').substring(0, 6).toUpperCase()}';

  Future<void> rename() async {
    final r = await editMyName(context, nickname);
    if (r != null && mounted) setState(() => nickname = r);
  }

  Future<void> wipe() async {
    final yes = await confirm(context, '계정을 삭제할까요?', '친구, 대화, 기억 노트, 피드, 코인, 프로필 사진이 모두 지워지고 되돌릴 수 없어요.', ok: '삭제하기', danger: true);
    if (!yes) return;
    await Repo.i.deleteEverything();
    await Local.clearAll();
    if (mounted) restartApp(context);
  }

  @override
  Widget build(BuildContext context) {
    return GScaffold(
      body: SafeArea(bottom: false, 
        child: Column(children: [
          const NavHeader('계정 정보 및 설정'),
          Expanded(
            child: ValueListenableBuilder(
              valueListenable: Local.changed,
              builder: (context, _, _) => FList(safeBottom: true, padding: const EdgeInsets.fromLTRB(20, 12, 20, 28), children: [
                const SectionTitle('내 프로필'),
                const SizedBox(height: 12),
                FGroup(children: [
                  ListRowTile('camera', '프로필 사진',
                      onTap: () => pickAvatar(context),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        MyAvatar(name: nickname, size: 32),
                        const SizedBox(width: 6),
                        const Icon(Ph.caretRight, size: 16, color: FC.muted),
                      ])),
                  ListRowTile('pencil', '내 이름',
                      onTap: rename,
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(nickname, style: FT.label(FC.ink2)),
                        const SizedBox(width: 6),
                        const Icon(Ph.caretRight, size: 16, color: FC.muted),
                      ])),
                ]),
                const SizedBox(height: 32),
                const SectionTitle('친구 초대'),
                const SizedBox(height: 12),
                FGroup(children: [
                  ListRowTile('ticket', '초대 코드',
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: invite));
                        toast(context, '초대 코드를 복사했어요');
                      },
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(invite, style: FT.label(FC.ink).copyWith(fontWeight: FontWeight.w600)),
                        const SizedBox(width: 6),
                        const Icon(Ph.copy, size: 16, color: FC.muted),
                      ])),
                  ListRowTile('globe', '링크 공유하기', onTap: () {
                    Clipboard.setData(const ClipboardData(text: 'https://feeler.kr/friend/'));
                    toast(context, '링크를 복사했어요. 친구에게 붙여 넣어 보내 주세요.');
                  }),
                ]),
                const SizedBox(height: 32),
                const SectionTitle('화면'),
                const SizedBox(height: 12),
                FCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      const Icon(Ph.moon, size: 22, color: FC.ink),
                      const SizedBox(width: 12),
                      Expanded(child: Text('화면 모드', style: FT.body())),
                      Seg(options: const ['라이트', '다크'], value: Local.dark ? '다크' : '라이트', onChanged: (v) {
                        if (v == '다크') toast(context, '다크 모드는 준비 중이에요');
                      }),
                    ]),
                    const SizedBox(height: 20),
                    Row(children: [
                      const Icon(Ph.chatCircle, size: 22, color: FC.ink),
                      const SizedBox(width: 12),
                      Expanded(child: Text('채팅 글자 크기', style: FT.body())),
                      Text(const ['아주 작게', '작게', '보통', '크게', '아주 크게'][Local.fontStep], style: FT.label(FC.ink2)),
                    ]),
                    const SizedBox(height: 12),
                    Row(children: [
                      Text('가', style: FT.caption(FC.ink2)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Slider(
                          value: Local.fontStep.toDouble(),
                          min: 0,
                          max: 4,
                          divisions: 4,
                          onChanged: (v) => Local.setFontStep(v.round()),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text('가', style: FT.sub(FC.ink2).copyWith(fontSize: 20)),
                    ]),
                    const SizedBox(height: 14),
                    BubbleBox(child: Text('오늘 시험 어땠어?', style: FT.body().copyWith(fontSize: Local.chatFont))),
                  ]),
                ),
                const SizedBox(height: 32),
                const SectionTitle('약관'),
                const SizedBox(height: 12),
                FGroup(children: [
                  ListRowTile('document', '이용약관', soon: true, onTap: () => soon(context, '이용약관', '정식 이용약관은 출시 전에 올라와요. 베타에서는 개인정보 처리방침을 확인해 주세요.')),
                  ListRowTile('shield', '개인정보 처리방침', onTap: () => launchUrl(Uri.parse(privacyUrl), mode: LaunchMode.externalApplication)),
                ]),
                const SizedBox(height: 22),
                Center(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: wipe,
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Text('계정 삭제', style: FT.caption(FC.muted).copyWith(decoration: TextDecoration.underline, decorationColor: FC.muted)),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
