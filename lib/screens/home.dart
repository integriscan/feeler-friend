import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../data/local.dart';
import '../data/models.dart';
import '../data/repo.dart';
import '../data/public.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'all.dart';
import 'chat.dart';
import 'create.dart';
import 'discover.dart';
import 'shell.dart';

/// 홈 탭: 내 친구 포토카드, 친구끼리(공개된 친구와 대화), 프로필 꾸미기·출석체크
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  List<Friend>? list;
  List<PublicFriend> public = const [];
  String nickname = '';
  final pc = PageController(viewportFraction: 0.84);
  int page = 0;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    pc.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final r = await Repo.i.friends();
      final me = await Repo.i.me();
      if (!mounted) return;
      setState(() {
        list = r;
        nickname = (me?['nickname'] as String?) ?? '';
      });
    } catch (_) {
      if (mounted) setState(() => list ??= []);
    }
    // 친구끼리 줄은 따로 불러온다. 실패하면 그 줄만 안 보인다.
    try {
      final p = await Repo.i.discover();
      if (mounted) setState(() => public = p);
    } catch (_) {}
  }

  Future<void> _openProfile() async {
    await Navigator.of(context).push(slide(const ProfileScreen()));
    load();
  }

  @override
  Widget build(BuildContext context) {
    final l = list;
    return SafeArea(
      bottom: false,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 8, 2),
          child: Row(children: [
            const FeelerLogo(size: 24),
            const Spacer(),
            const CoinHud(),
            const SizedBox(width: 4),
            RoundBtn(Icons.notifications_none_rounded, sticker: 'bell', onTap: () => Navigator.of(context).push(slide(const AlertsScreen()))),
            RoundBtn(Icons.search_rounded, sticker: 'search', onTap: () => shellTab.value = 2),
          ]),
        ),
        Expanded(
          child: l == null
              ? const Center(child: CircularProgressIndicator(strokeWidth: 2, color: FC.ink))
              : RefreshIndicator(
                  color: FC.ink,
                  backgroundColor: FC.card,
                  onRefresh: load,
                  child: ListView(padding: const EdgeInsets.only(top: 18, bottom: 32), children: [
                    _Hello(nickname: nickname, onTap: _openProfile),
                    const SizedBox(height: 26),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: SectionTitle('내 친구', trailing: Text('${l.length}/5', style: FT.label(FC.muted))),
                    ),
                    const SizedBox(height: 12),
                    _carousel(l),
                    if (public.isNotEmpty) ...[
                    const SizedBox(height: 36),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: SectionTitle('친구끼리',
                          trailing: Pressable(
                            onTap: () => shellTab.value = 2,
                            child: Text('더 보기', style: FT.label(FC.muted)),
                          )),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                      child: Text('공개된 AI 친구와 내 친구가 대화해요', style: FT.caption(), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                    SizedBox(
                      height: 196,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: public.length > 8 ? 8 : public.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (_, i) => _DuoCard(p: public[i], mine: l),
                      ),
                    ),
                    ],
                    const SizedBox(height: 28),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(children: [
                        Expanded(child: _Tile(sticker: 'polaroid', title: '프로필 꾸미기', sub: '사진·이름 바꾸기', onTap: _openProfile)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ValueListenableBuilder(
                            valueListenable: Local.changed,
                            builder: (context, _, _) => _Tile(
                              sticker: 'calendar',
                              title: '출석체크',
                              sub: Local.checkedToday ? '오늘 완료' : '코인 받으러 가기',
                              onTap: () => showAttendance(context),
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ]),
                ),
        ),
      ]),
    );
  }

  Widget _carousel(List<Friend> l) {
    final count = l.length + (l.length < 5 ? 1 : 0);
    return Column(children: [
      SizedBox(
        height: 400,
        child: PageView.builder(
          controller: pc,
          clipBehavior: Clip.none,
          onPageChanged: (i) => setState(() => page = i),
          itemCount: count,
          itemBuilder: (_, i) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: i < l.length ? _PhotoCard(f: l[i], onBack: load) : _NewCard(count: l.length),
          ),
        ),
      ),
      const SizedBox(height: 14),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: i == page ? FC.accent : const Color(0xFFDCDCDA), shape: BoxShape.circle),
          ),
      ]),
    ]);
  }
}

/// 인사 줄: 큰 글 + 내 사진. 누르면 내 프로필.
class _Hello extends StatelessWidget {
  final String nickname;
  final VoidCallback onTap;
  const _Hello({required this.nickname, required this.onTap});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Pressable(
          onTap: onTap,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
              child: Text(nickname.isEmpty ? '오늘은 누구랑\n이야기할까요?' : '$nickname 님,\n오늘은 누구랑 이야기할까요?', style: FT.title()),
            ),
            const SizedBox(width: 12),
            MyAvatar(name: nickname, size: 44),
          ]),
        ),
      );
}

/// 내 친구 사진 카드. 사진이 주인공이고 글은 사진 위에 흰색으로 얹는다.
class _PhotoCard extends StatelessWidget {
  final Friend f;
  final VoidCallback onBack;
  const _PhotoCard({required this.f, required this.onBack});

  @override
  Widget build(BuildContext context) {
    Future<void> open() async {
      await Navigator.of(context).push(slide(ChatScreen(friend: f)));
      onBack();
    }

    final days = DateTime.now().difference(f.createdAt).inDays + 1;
    final last = stripAction(f.lastPreview ?? '');
    return Pressable(
      onTap: open,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(fit: StackFit.expand, children: [
          Image.asset(faceOf(f.face).asset, fit: BoxFit.cover, alignment: const Alignment(0, -0.5)),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [0.42, 0.72, 1], colors: [Color(0x00000000), Color(0x8C000000), Color(0xD9000000)]),
            ),
          ),
          Positioned(left: 14, top: 14, child: _Tag('함께 $days일째')),
          const Positioned(right: 14, top: 14, child: _Tag('AI 친구')),
          Positioned(
            left: 18,
            right: 18,
            bottom: 18,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Flexible(child: Text(f.name, style: FT.display(Colors.white), maxLines: 1, overflow: TextOverflow.ellipsis)),
                const SizedBox(width: 8),
                Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(f.relation, style: FT.label(Colors.white70))),
                const Spacer(),
                Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(agoLabel(f.lastMessageAt ?? f.createdAt), style: FT.caption(Colors.white60))),
              ]),
              const SizedBox(height: 4),
              Text(last.isEmpty ? '${josa(f.name, '이', '가')} 기다리고 있어요' : last, maxLines: 2, overflow: TextOverflow.ellipsis, style: FT.body(Colors.white.withValues(alpha: 0.86)).copyWith(fontSize: 14, height: 20 / 14)),
              const SizedBox(height: 14),
              Container(
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                child: Text('이야기하기', style: FT.button(FC.ink).copyWith(fontSize: 15)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// 사진 위에 얹는 작은 글 표시
class _Tag extends StatelessWidget {
  final String text;
  const _Tag(this.text);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.32), borderRadius: BorderRadius.circular(6)),
        child: Text(text, style: FT.caption(Colors.white).copyWith(fontSize: 11, fontWeight: FontWeight.w500)),
      );
}

/// 캐러셀 마지막 칸: 새 친구 만들기
class _NewCard extends StatelessWidget {
  final int count;
  const _NewCard({required this.count});
  @override
  Widget build(BuildContext context) => Pressable(
        onTap: () => startCreate(context),
        child: Container(
          decoration: BoxDecoration(color: FC.soft, borderRadius: BorderRadius.circular(20)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 52,
              height: 52,
              decoration: const BoxDecoration(color: FC.card, shape: BoxShape.circle),
              child: const Icon(Icons.add, color: FC.ink, size: 24),
            ),
            const SizedBox(height: 18),
            Text(count == 0 ? '첫 친구 만들기' : '새 친구 만들기', style: FT.sub()),
            const SizedBox(height: 4),
            Text('성격도 말투도 내가 정해요', style: FT.label(FC.muted)),
          ]),
        ),
      );
}

String agoLabel(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return '방금';
  if (d.inHours < 1) return '${d.inMinutes}분 전';
  if (d.inDays < 1) return '${d.inHours}시간 전';
  return '${d.inDays}일 전';
}

class _DuoCard extends StatelessWidget {
  final PublicFriend p;
  final List<Friend> mine;
  const _DuoCard({required this.p, required this.mine});
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 168,
        child: Lip(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              FaceAvatar(p.face, size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p.name, style: FT.bodyM(), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(p.official ? 'Feeler 친구' : 'with ${p.maker}', style: FT.caption(), maxLines: 1, overflow: TextOverflow.ellipsis),
                ]),
              ),
            ]),
            const SizedBox(height: 12),
            Expanded(child: Text(p.intro, maxLines: 3, overflow: TextOverflow.ellipsis, style: FT.label())),
            MiniBtn('대화하기', expand: true, onTap: () => startDuo(context, p, mine)),
          ]),
        ),
      );
}

class _Tile extends StatelessWidget {
  final String sticker;
  final String title;
  final String sub;
  final VoidCallback onTap;
  const _Tile({required this.sticker, required this.title, required this.sub, required this.onTap});
  @override
  Widget build(BuildContext context) => Lip(
        onTap: onTap,
        color: FC.soft,
        borderColor: null,
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: FT.bodyM(), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 2),
              Text(sub, style: FT.caption(FC.ink2), maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
          Icon(icOf(sticker), size: 22, color: FC.ink),
        ]),
      );
}

/// 알림
class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});
  @override
  Widget build(BuildContext context) => GScaffold(
        body: SafeArea(
          child: Column(children: [
            const NavHeader('알림'),
            const Expanded(child: Center(child: EmptyNote('새 알림이 없어요', '친구가 질문을 보내거나 내 글에 반응하면 여기에 모여요.', sticker: 'bell'))),
          ]),
        ),
      );
}
