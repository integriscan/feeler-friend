import 'package:flutter/material.dart';

import '../data/repo.dart';
import '../data/track.dart';
import '../theme.dart';
import '../widgets/ui.dart';

/// 이용권. 베타에서는 결제를 받지 않는다(페이크 도어). 전화번호도 받지 않는다.
class PassScreen extends StatefulWidget {
  const PassScreen({super.key});
  @override
  State<PassScreen> createState() => _PassScreenState();
}

class _PassScreenState extends State<PassScreen> {
  String plan = 'plus';
  bool busy = false;

  @override
  void initState() {
    super.initState();
    Track.event('pass_view');
  }

  Future<void> start() async {
    setState(() => busy = true);
    Track.event('price_click', {'plan': plan});
    try {
      await Repo.i.passInterest(plan);
    } catch (_) {}
    if (!mounted) return;
    setState(() => busy = false);
    await showFSheet(context,
        title: '아직 결제를 받지 않아요',
        sticker: 'lock',
        builder: (ctx) => Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('베타 기간이라 이용권은 출시 때 열려요.\n관심 가져 주셔서 고마워요. 출시되면 앱에서 먼저 알려 드릴게요.', style: FT.body(FC.ink2), textAlign: TextAlign.center),
                const SizedBox(height: 20),
                FButton('확인', onTap: () => Navigator.pop(ctx)),
              ]),
            ));
  }

  Widget _plan(String id, String name, String price, List<String> items, {bool best = false, required String sticker}) {
    final sel = plan == id;
    return Pressable(
      onTap: () => setState(() => plan = id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: FC.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: sel ? FC.accent : FC.line, width: sel ? 1.5 : 1),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(name, style: FT.sub()),
            if (best) ...[const SizedBox(width: 8), const Ribbon('추천')],
            const Spacer(),
            Icon(sel ? Ph.checkCircleFill : Ph.circle, size: 22, color: sel ? FC.accent : const Color(0xFFD4D4D2)),
          ]),
          const SizedBox(height: 6),
          Text(price, style: FT.title()),
          const SizedBox(height: 14),
          for (final it in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(children: [
                const Icon(Ph.check, size: 14, color: FC.ink2),
                const SizedBox(width: 8),
                Expanded(child: Text(it, style: FT.label(FC.ink2))),
              ]),
            ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GScaffold(
      body: SafeArea(
        child: Column(children: [
          const NavHeader('이용권'),
          Expanded(
            child: FList(padding: const EdgeInsets.fromLTRB(20, 16, 20, 16), children: [
              Text('친구들과\n더 오래 이야기해요', style: FT.display()),
              const SizedBox(height: 8),
              Text('친구를 더 만들고 더 좋은 모델로 이야기해요.', style: FT.label(FC.muted)),
              const SizedBox(height: 28),
              _plan('basic', '기본', '월 4,900원', ['하루 100번 대화', '친구 5명까지', '사진 하루 5장'], sticker: 'ticket'),
              const SizedBox(height: 10),
              _plan('plus', '플러스', '월 9,900원', ['대화 제한 없음', '친구 15명까지', '매달 코인 1,000개', '음성 통화 한 달 30분', '메시지 600자까지', '기억 노트·행동 지침 4배 길게'],
                  best: true, sticker: 'crown'),
              const SizedBox(height: 16),
              const NoteBox('베타 기간에는 아직 결제를 받지 않아요. 가격을 누르면 관심만 기록돼요.', sticker: 'clock'),
            ]),
          ),
          Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 16), child: FButton('이 가격으로 시작하기', busy: busy, onTap: start)),
        ]),
      ),
    );
  }
}
