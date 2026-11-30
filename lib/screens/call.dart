import 'dart:async';

import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/track.dart';
import '../theme.dart';
import '../widgets/ui.dart';

/// 음성 통화 화면: 가운데 사진, 이름, 주제 칩 3개, 끊기.
/// 베타에서는 소리가 연결되지 않는다. 화면 위에 그렇게 적는다.
class CallScreen extends StatefulWidget {
  final Friend friend;
  const CallScreen({super.key, required this.friend});
  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  int sec = 0;
  bool mute = false;
  bool speaker = true;
  Timer? t;

  @override
  void initState() {
    super.initState();
    Track.event('call_open');
    t = Timer.periodic(const Duration(seconds: 1), (_) => mounted ? setState(() => sec++) : null);
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  Widget _btn(String label, {String? sticker, IconData? icon, bool on = false, bool end = false, double size = 60, VoidCallback? onTap}) => Column(mainAxisSize: MainAxisSize.min, children: [
        Pressable(
          onTap: onTap,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(color: end ? FC.danger : (on ? Colors.white : Colors.white.withValues(alpha: 0.12)), shape: BoxShape.circle),
            child: Icon(icon ?? icOf(sticker!), size: size * 0.4, color: end ? Colors.white : (on ? FC.ink : Colors.white)),
          ),
        ),
        const SizedBox(height: 10),
        Text(label, style: FT.caption(Colors.white60)),
      ]);

  @override
  Widget build(BuildContext context) {
    final f = widget.friend;
    final mm = (sec ~/ 60).toString().padLeft(2, '0');
    final ss = (sec % 60).toString().padLeft(2, '0');
    final pulse = (sec % 2) == 0;
    return GScaffold(
      dark: true,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 18, 28, 0),
            child: Text('미리 보기 - 베타에서는 음성 통화가 아직 연결되지 않아요. 통화는 한 달 30분까지 이용권에 들어가요.', style: FT.caption(Colors.white54), textAlign: TextAlign.center),
          ),
          const Spacer(),
          SizedBox(
            width: 200,
            height: 200,
            child: Stack(alignment: Alignment.center, children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 1000),
                curve: Curves.easeInOut,
                width: pulse ? 200 : 172,
                height: pulse ? 200 : 172,
                decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: pulse ? 0.04 : 0.09)),
              ),
              FaceAvatar(f.face, size: 148),
            ]),
          ),
          const SizedBox(height: 22),
          Text(f.name, style: FT.display(FC.onAccent)),
          const SizedBox(height: 4),
          Text('AI 친구 · 통화 중 $mm:$ss', style: FT.label(Colors.white60).copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
          const SizedBox(height: 36),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 8, children: [
              for (final x in ['오늘 하루 어땠어?', '주말에 뭐 할까', '요즘 듣는 노래'])
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(999), border: Border.all(color: Colors.white24, width: 1)),
                  child: Text(x, style: FT.label(Colors.white70)),
                ),
            ]),
          ),
          const Spacer(),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, crossAxisAlignment: CrossAxisAlignment.end, children: [
            _btn(mute ? '음소거 켬' : '음소거', sticker: 'mic', on: mute, onTap: () => setState(() => mute = !mute)),
            _btn('끊기', icon: Ph.phoneDisconnectFill, end: true, size: 68, onTap: () => Navigator.of(context).pop()),
            _btn('스피커', sticker: 'speaker', on: speaker, onTap: () => setState(() => speaker = !speaker)),
          ]),
          const SizedBox(height: 34),
        ]),
      ),
    );
  }
}
