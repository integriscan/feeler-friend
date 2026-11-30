import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import '../widgets/ui.dart';

/// 앱을 열 때마다 처음 뜨는 Feeler 화면: 대표 색 바탕에 흰 워드마크만 조용히 나타난다.
class SplashView extends StatefulWidget {
  final String? error;
  const SplashView({super.key, this.error});
  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> with TickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..forward();
  late final AnimationController loop = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();

  @override
  void dispose() {
    c.dispose();
    loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fade = CurvedAnimation(parent: c, curve: Curves.easeOut);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: FC.accent,
        body: SafeArea(
          child: SizedBox(
            width: double.infinity,
            child: Column(children: [
              Expanded(
                child: FadeTransition(
                  opacity: fade,
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const FeelerLogo(size: 44, fill: Colors.white),
                    const SizedBox(height: 10),
                    Text('내 이야기를 기억하는 AI 친구', style: FT.label(Colors.white.withValues(alpha: 0.86))),
                  ]),
                ),
              ),
              if (widget.error != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(32, 0, 32, 24),
                  child: Text(widget.error!, style: FT.label(Colors.white), textAlign: TextAlign.center),
                )
              else
                Padding(padding: const EdgeInsets.only(bottom: 26), child: _Dots(loop)),
              Padding(padding: const EdgeInsets.only(bottom: 16), child: Text('모든 친구는 AI로 만든 가상 인물이에요', style: FT.caption(Colors.white.withValues(alpha: 0.8)))),
            ]),
          ),
        ),
      ),
    );
  }
}

/// 불러오는 중 점 세 개
class _Dots extends StatelessWidget {
  final Animation<double> a;
  const _Dots(this.a);
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: a,
        builder: (_, _) => Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 3; i++)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: 5,
              height: 5,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.3 + 0.7 * (0.5 + 0.5 * math.sin((a.value * 2 - i * 0.33) * math.pi))), shape: BoxShape.circle),
            ),
        ]),
      );
}
