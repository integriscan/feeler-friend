import 'package:flutter/material.dart';

import '../data/local.dart';
import '../data/models.dart';
import '../main.dart';
import '../data/repo.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'all.dart';
import 'chat.dart';
import 'create.dart';
import 'discover.dart';
import 'feed.dart';
import 'home.dart';

/// 지금 고른 탭. 다른 화면에서 탭을 바꿀 때 쓴다(예: 홈의 검색 → 발견).
final shellTab = ValueNotifier<int>(0);

/// 탭 5개: 홈, 채팅, 발견, 피드, 전체. 아래 탭 줄은 스티커 아이콘.
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

const _tabs = [('홈', 'home'), ('채팅', 'chat'), ('발견', 'compass'), ('피드', 'diary'), ('전체', 'grid')];

class _ShellState extends State<Shell> with RouteAware {
  final homeKey = GlobalKey<HomeScreenState>();
  final chatKey = GlobalKey<_ChatListState>();
  final feedKey = GlobalKey<FeedScreenState>();

  @override
  void initState() {
    super.initState();
    shellTab.value = 0;
    shellTab.addListener(_onTab);
    Local.sync();
  }

  void _onTab() {
    if (!mounted) return;
    setState(() {});
    _reload(shellTab.value);
  }

  void _reload(int i) {
    if (i == 0) homeKey.currentState?.load();
    if (i == 1) chatKey.currentState?.load();
    if (i == 3) feedKey.currentState?.load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final r = ModalRoute.of(context);
    if (r != null) routeObserver.subscribe(this, r);
  }

  @override
  void dispose() {
    shellTab.removeListener(_onTab);
    routeObserver.unsubscribe(this);
    super.dispose();
  }

  /// 채팅방 같은 위 화면에서 돌아오면 지금 탭을 새로 불러온다.
  @override
  void didPopNext() {
    homeKey.currentState?.load();
    chatKey.currentState?.load();
    if (shellTab.value == 3) feedKey.currentState?.load();
  }

  @override
  Widget build(BuildContext context) {
    final tab = shellTab.value;
    return GScaffold(
      body: IndexedStack(index: tab, children: [
        HomeScreen(key: homeKey),
        ChatList(key: chatKey),
        const DiscoverScreen(),
        FeedScreen(key: feedKey),
        const AllScreen(),
      ]),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(color: FC.card, border: Border(top: BorderSide(color: FC.line, width: 1))),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 54,
            child: Row(children: [
              for (var i = 0; i < _tabs.length; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      if (shellTab.value == i) {
                        _reload(i);
                      } else {
                        shellTab.value = i;
                      }
                    },
                    child: _TabItem(label: _tabs[i].$1, sticker: _tabs[i].$2, on: tab == i),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// 탭 하나: 고르면 대표 색의 채운 아이콘과 글자, 아니면 선 아이콘 + 회색 글자.
class _TabItem extends StatelessWidget {
  final String label;
  final String sticker;
  final bool on;
  const _TabItem({required this.label, required this.sticker, required this.on});
  @override
  Widget build(BuildContext context) => Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icOf(sticker, fill: on), size: 25, color: on ? FC.accent : FC.muted),
        const SizedBox(height: 3),
        Text(label, style: FT.caption(on ? FC.accent : FC.muted).copyWith(fontSize: 10.5, fontWeight: on ? FontWeight.w600 : FontWeight.w500)),
      ]);
}

/// 탭 화면 맨 위 줄: 제목 + 오른쪽 버튼들
class TabHeader extends StatelessWidget {
  final String title;
  final List<Widget> actions;
  final Color? color;
  const TabHeader(this.title, {super.key, this.actions = const [], this.color});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 8, 6),
        child: SizedBox(
          height: 40,
          child: Row(children: [
            Text(title, style: FT.title(color ?? FC.ink)),
            const Spacer(),
            for (final a in actions) Padding(padding: const EdgeInsets.only(left: 4), child: a),
          ]),
        ),
      );
}

String whenLabel(DateTime? t) {
  if (t == null) return '';
  final now = DateTime.now();
  if (t.year == now.year && t.month == now.month && t.day == now.day) {
    final ap = t.hour < 12 ? '오전' : '오후';
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '$ap $h:${t.minute.toString().padLeft(2, '0')}';
  }
  final y = now.subtract(const Duration(days: 1));
  if (t.year == y.year && t.month == y.month && t.day == y.day) return '어제';
  return '${t.month}월 ${t.day}일';
}

/// 채팅 탭: 친구 채팅방, 친구끼리
class ChatList extends StatefulWidget {
  const ChatList({super.key});
  @override
  State<ChatList> createState() => _ChatListState();
}

class _ChatListState extends State<ChatList> {
  List<Friend>? list;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final r = await Repo.i.friends();
      if (mounted) setState(() => list = r);
    } catch (_) {
      if (mounted) setState(() => list = []);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = list;
    return SafeArea(
      bottom: false,
      child: Column(children: [
        TabHeader('채팅', actions: [const CoinHud(), RoundBtn(Icons.add_rounded, onTap: () => showMakeSheet(context))]),
        Expanded(
          child: l == null
              ? const Center(child: CircularProgressIndicator(strokeWidth: 2, color: FC.ink))
              : RefreshIndicator(color: FC.ink, backgroundColor: FC.card,
                  onRefresh: load,
                  child: ListView(padding: const EdgeInsets.fromLTRB(20, 14, 20, 28), children: [
                    SectionTitle('친구 채팅방', trailing: Text('${l.length}/5', style: FT.label(FC.muted))),
                    const SizedBox(height: 6),
                    if (l.isEmpty) const EmptyNote('아직 친구가 없어요', '첫 친구를 만들고 이야기를 시작해 보세요.', sticker: 'chat'),
                    for (final f in l) ...[
                      Pressable(
                        onTap: () async {
                          await Navigator.of(context).push(slide(ChatScreen(friend: f)));
                          load();
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(children: [
                            FaceAvatar(f.face, size: 56),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Row(children: [
                                  Flexible(child: Text(f.name, style: FT.heading(), overflow: TextOverflow.ellipsis)),
                                  const SizedBox(width: 6),
                                  const AiBadge(),
                                  const SizedBox(width: 6),
                                  Text(f.relation, style: FT.caption()),
                                  const Spacer(),
                                  Text(whenLabel(f.lastMessageAt), style: FT.caption()),
                                ]),
                                const SizedBox(height: 4),
                                Text(stripAction(f.lastPreview ?? '${josa(f.name, '이', '가')} 기다리고 있어요'), maxLines: 1, overflow: TextOverflow.ellipsis, style: FT.label()),
                              ]),
                            ),
                          ]),
                        ),
                      ),
                      const Divider(height: 1, thickness: 1, color: FC.line),
                    ],
                    if (l.length < 5) ...[const SizedBox(height: 16), DashedAdd('새 친구 만들기', onTap: () => startCreate(context))],
                    const SizedBox(height: 36),
                    const SectionTitle('친구끼리'),
                    const SizedBox(height: 12),
                    Lip(
                      onTap: () => shellTab.value = 2,
                      expand: true,
                      color: FC.soft,
                      borderColor: null,
                      padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('친구끼리 대화하기', style: FT.bodyM()),
                            const SizedBox(height: 2),
                            Text('공개된 AI 친구와 내 친구가 만나요', style: FT.caption(FC.ink2)),
                          ]),
                        ),
                        const Icon(Ph.arrowRight, size: 20, color: FC.ink),
                      ]),
                    ),
                  ]),
                ),
        ),
      ]),
    );
  }
}

/// 작은 숫자 알약(1/5 같은 것)
class CountPill extends StatelessWidget {
  final String text;
  const CountPill(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Text(text, style: FT.label(FC.muted));
}

/// 홈·채팅의 ＋: 그룹챗을 뺀 뒤로는 고를 것이 하나라 바로 새 친구 만들기로 간다.
Future<void> showMakeSheet(BuildContext context) => startCreate(context);

class DashedAdd extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const DashedAdd(this.label, {super.key, required this.onTap});
  @override
  Widget build(BuildContext context) => Lip(
        onTap: onTap,
        expand: true,
        height: 48,
        radius: 14,
        borderColor: const Color(0xFFDCDCDA),
        alignment: Alignment.center,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Ph.plus, size: 16, color: FC.ink),
          const SizedBox(width: 6),
          Text(label, style: FT.bodyM()),
        ]),
      );
}
