import 'package:flutter/material.dart';

import '../data/repo.dart';
import '../data/track.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'create.dart';

/// 시작 화면: 사진 세 장을 나란히 + 한 줄 소개
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return GScaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox(height: 14),
            const FeelerLogo(size: 26),
            const SizedBox(height: 28),
            // 가운데 한 장은 크게, 양옆 두 장은 화면 밖으로 살짝 걸친다.
            Expanded(
              child: LayoutBuilder(builder: (_, b) {
                final h = b.maxHeight;
                final w = (h * 0.76).clamp(0.0, b.maxWidth * 0.68);
                final sw = w * 0.86, sh = h * 0.86;
                return Stack(clipBehavior: Clip.none, children: [
                  Positioned(left: (b.maxWidth - w) / 2 - sw - 10, top: (h - sh) / 2, width: sw, height: sh, child: _photo('seojin')),
                  Positioned(left: (b.maxWidth + w) / 2 + 10, top: (h - sh) / 2, width: sw, height: sh, child: _photo('rowoon')),
                  Positioned(left: (b.maxWidth - w) / 2, top: 0, width: w, height: h, child: _photo('harin')),
                ]);
              }),
            ),
            const SizedBox(height: 32),
            Text('내 이야기를 기억하는\nAI 친구', style: FT.display().copyWith(fontSize: 28, height: 37 / 28)),
            const SizedBox(height: 10),
            Text('친구를 만들고 매일 이야기 나눠요.\n어제 한 말도, 다음 주 약속도 기억해요.', style: FT.body(FC.ink2)),
            const SizedBox(height: 28),
            FButton('친구 만들기', height: 54, onTap: () => Navigator.of(context).push(slide(const NicknameScreen()))),
            const SizedBox(height: 14),
            Center(child: Text('모든 친구는 AI로 만든 가상 인물이에요 · 만 14세 이상', style: FT.caption())),
            const SizedBox(height: 12),
          ]),
        ),
      ),
    );
  }

  Widget _photo(String face) => ClipRRect(borderRadius: BorderRadius.circular(18), child: Image.asset('assets/faces/$face.jpg', fit: BoxFit.cover));
}

/// 내 이름 + 나이 확인. 친구가 나를 부를 이름이다.
class NicknameScreen extends StatefulWidget {
  const NicknameScreen({super.key});
  @override
  State<NicknameScreen> createState() => _NicknameScreenState();
}

class _NicknameScreenState extends State<NicknameScreen> {
  final ctrl = TextEditingController();
  bool age = false;
  bool ai = false;
  bool busy = false;

  bool get ok => ctrl.text.trim().isNotEmpty && ctrl.text.trim().length <= 12 && age && ai;

  Future<void> next() async {
    setState(() => busy = true);
    try {
      await Repo.i.saveMe(ctrl.text.trim());
      Track.event('onboard_name');
      if (!mounted) return;
      Navigator.of(context).push(slide(CreateStep1(nickname: ctrl.text.trim())));
    } catch (e) {
      if (mounted) toast(context, '저장하지 못했어요. 인터넷 연결을 확인해 주세요.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GScaffold(
      body: SafeArea(
        child: Column(children: [
          const NavHeader(''),
          Expanded(
            child: FList(padding: const EdgeInsets.fromLTRB(20, 16, 20, 16), children: [
              Text('친구가 나를\n뭐라고 부를까요?', style: FT.display()),
              const SizedBox(height: 8),
              Text('별명도 좋아요. 나중에 바꿀 수 있어요.', style: FT.label(FC.muted)),
              const SizedBox(height: 32),
              CardTitle('pencil', '내 이름', trailing: Text('${ctrl.text.trim().length}/12', style: FT.caption())),
              const SizedBox(height: 10),
              _Field(controller: ctrl, hint: '예: 꿀', max: 12, onChanged: (_) => setState(() {})),
              const SizedBox(height: 32),
              const CardTitle('shield', '시작하기 전에'),
              const SizedBox(height: 14),
              _Check(value: age, label: '만 14세 이상이에요', onChanged: (v) => setState(() => age = v)),
              const SizedBox(height: 14),
              _Check(value: ai, label: '친구들은 AI로 만든 가상 인물이라는 걸 알고 있어요', onChanged: (v) => setState(() => ai = v)),
            ]),
          ),
          Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 16), child: FButton('다음', busy: busy, onTap: ok ? next : null)),
        ]),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final int max;
  final ValueChanged<String>? onChanged;
  const _Field({super.key, required this.controller, required this.hint, required this.max, this.onChanged});
  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        maxLength: max,
        onChanged: onChanged,
        style: FT.body(),
        decoration: fDeco(hint: hint),
      );
}

class FField extends _Field {
  const FField({super.key, required super.controller, required super.hint, required super.max, super.onChanged});
}

class _Check extends StatelessWidget {
  final bool value;
  final String label;
  final ValueChanged<bool> onChanged;
  const _Check({required this.value, required this.label, required this.onChanged});
  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: Row(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: value ? FC.accent : FC.card,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: value ? FC.accent : const Color(0xFFD4D4D2), width: 1.5),
            ),
            child: value ? const Icon(Ph.checkBold, size: 13, color: FC.onAccent) : null,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: FT.body(FC.ink))),
        ]),
      );
}
