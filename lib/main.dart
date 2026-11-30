import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'data/local.dart';
import 'data/repo.dart';
import 'data/track.dart';
import 'screens/create.dart';
import 'screens/onboarding.dart';
import 'screens/shell.dart';
import 'screens/splash.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);
  await Track.init();
  await Local.init();
  runApp(const FeelerFriendApp());
}

/// 개발용: 디버그 빌드에서만 --dart-define=FF_PREVIEW=welcome 으로 시작 화면을 바로 본다(서버에 닿지 않음).
const _preview = String.fromEnvironment('FF_PREVIEW');

final _appKey = GlobalKey<_FeelerFriendAppState>();
final routeObserver = RouteObserver<ModalRoute<void>>();

void restartApp(BuildContext context) => _appKey.currentState?.restart();

class FeelerFriendApp extends StatefulWidget {
  const FeelerFriendApp({Key? key}) : super(key: key ?? const ValueKey('app'));
  @override
  State<FeelerFriendApp> createState() => _FeelerFriendAppState();
}

class _FeelerFriendAppState extends State<FeelerFriendApp> {
  Key k = UniqueKey();
  void restart() => setState(() => k = UniqueKey());
  @override
  Widget build(BuildContext context) => MaterialApp(
        key: k,
        title: 'Feeler 친구',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        navigatorObservers: [routeObserver],
        // 넓은 화면(웹, 태블릿)에서는 가운데에 폰 너비로 띄운다.
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          if (mq.size.width <= 560) return child!;
          const w = 440.0;
          return ColoredBox(
            color: const Color(0xFFE9EBF2),
            child: Center(
              child: ClipRect(
                child: SizedBox(
                  width: w,
                  child: MediaQuery(data: mq.copyWith(size: Size(w, mq.size.height)), child: child!),
                ),
              ),
            ),
          );
        },
        home: (kDebugMode && _preview == 'welcome') ? const WelcomeScreen() : const Gate(),
      );
}

/// 처음이면 시작 화면, 이름만 있으면 친구 만들기, 친구가 있으면 탭 화면.
class Gate extends StatefulWidget {
  const Gate({super.key});
  @override
  State<Gate> createState() => _GateState();
}

class _GateState extends State<Gate> {
  Widget? next;
  String? error;

  @override
  void initState() {
    super.initState();
    decide();
  }

  final _started = DateTime.now();

  /// Feeler 첫 화면을 최소 1.4초는 보여 준다.
  Future<void> _go(Widget w) async {
    final left = const Duration(milliseconds: 1400) - DateTime.now().difference(_started);
    if (left > Duration.zero) await Future.delayed(left);
    if (mounted) setState(() => next = w);
  }

  Future<void> decide() async {
    try {
      await Repo.i.ensureSession();
      final me = await Repo.i.me();
      Track.event(me == null ? 'app_open' : 'return_open');
      if (me == null) {
        await _go(const WelcomeScreen());
        return;
      }
      final fl = await Repo.i.friends();
      await _go(fl.isEmpty ? CreateStep1(nickname: me['nickname']) : const Shell());
    } catch (e) {
      setState(() => error = '연결하지 못했어요. 인터넷 연결을 확인하고 다시 열어 주세요.');
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        child: next ?? SplashView(key: const ValueKey('splash'), error: error),
      );
}
