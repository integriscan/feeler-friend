import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// "클린" 색 (docs/클린_리디자인_2026-11-28.md 3장, docs/대표색_리서치_20대여성_2026-11-28.md 와 같음)
/// 흰 바탕 + 검정 글자 + 대표 색 하나(Feeler 로즈). 대표 색은 로고, 큰 버튼, 고른 탭, 고른 것 표시에 쓴다.
class FC {
  // 바탕
  static const bg = Color(0xFFFFFFFF);
  static const bgTop = bg;
  static const bgMid = bg;
  static const bgBot = bg;
  static const card = Color(0xFFFFFFFF);
  static const soft = Color(0xFFF5F5F4);
  // 글자
  static const ink = Color(0xFF1A1A1C);
  static const ink2 = Color(0xFF57575C);
  static const muted = Color(0xFFA1A1A6);
  // 선
  static const line = Color(0xFFECECEA);
  static const lip = line;
  // 대표 색(하나뿐). 흰 글자를 올려도 읽히는 밝기(명암비 4.6:1)로 맞췄다.
  static const accent = Color(0xFFD23A66); // 로고, 큰 버튼, 고른 탭
  static const accentPress = Color(0xFFB62654); // 옅은 면 위의 글자
  static const accentSoft = Color(0xFFFFEAED); // 내 말풍선, 고른 칩의 면
  static const accentLine = Color(0xFFFDD1D8); // 옅은 면의 테두리
  static const accentInk = accentPress;
  static const brand = accent;
  // 코인(작은 아이콘에만)
  static const lemon = Color(0xFFF2B200);
  static const lemonLip = Color(0xFFD99A00);
  static const lemonSoft = soft;
  static const lemonInk = ink;
  // 예전 보조색 자리는 모두 무채색으로 돌린다
  static const sky = ink2;
  static const skyLip = ink2;
  static const skySoft = soft;
  static const lilac = ink2;
  static const lilacLip = ink2;
  static const lilacSoft = soft;
  static const mint = Color(0xFF12A87E);
  static const danger = Color(0xFFE5484D);
  static const dangerLip = danger;
  // 어두운 화면(통화)
  static const navy = Color(0xFF111113);
  static const navy2 = Color(0xFF1C1C1F);
  static const onAccent = Color(0xFFFFFFFF);

  static const _flatInk = LinearGradient(colors: [ink, ink]);
  static const pinkGrad = _flatInk;
  static const lemonGrad = LinearGradient(colors: [soft, soft]);
  static const lilacGrad = LinearGradient(colors: [soft, soft]);
  static const skyGrad = LinearGradient(colors: [soft, soft]);
  static const passGrad = _flatInk;
  static const holo = [line, line];
}

/// 글꼴: 영문·숫자는 Inter, 한글은 Noto Sans KR (둘을 합치면 Pretendard와 같은 계열).
/// 제목도 같은 글꼴의 굵기만 올려 쓴다. 장식 글꼴은 쓰지 않는다.
class FT {
  static TextStyle _b(double size, double lh, FontWeight w, Color c, [double ls = -0.2]) =>
      GoogleFonts.inter(fontSize: size, height: lh / size, fontWeight: w, color: c, letterSpacing: ls)
          .copyWith(fontFamilyFallback: [GoogleFonts.notoSansKr(fontWeight: w).fontFamily!]);

  static TextStyle logo([Color c = FC.accent]) => _b(24, 28, FontWeight.w800, c, -1.0);
  static TextStyle display([Color c = FC.ink]) => _b(26, 34, FontWeight.w700, c, -0.6);
  static TextStyle title([Color c = FC.ink]) => _b(22, 30, FontWeight.w700, c, -0.5);
  static TextStyle sub([Color c = FC.ink]) => _b(17, 24, FontWeight.w700, c, -0.3);
  static TextStyle heading([Color c = FC.ink]) => _b(16, 22, FontWeight.w600, c, -0.3);
  static TextStyle body([Color c = FC.ink]) => _b(15, 22, FontWeight.w400, c);
  static TextStyle bodyM([Color c = FC.ink]) => _b(15, 22, FontWeight.w600, c);
  static TextStyle label([Color c = FC.ink2]) => _b(13, 18, FontWeight.w500, c, -0.1);
  static TextStyle caption([Color c = FC.muted]) => _b(12, 16, FontWeight.w400, c, -0.1);
  static TextStyle button([Color c = FC.onAccent]) => _b(16, 22, FontWeight.w600, c);
}

ThemeData buildTheme() {
  final base = ThemeData(useMaterial3: true, brightness: Brightness.light);
  return base.copyWith(
    scaffoldBackgroundColor: FC.bg,
    colorScheme: const ColorScheme.light(primary: FC.accent, onPrimary: FC.onAccent, secondary: FC.accent, surface: FC.card, onSurface: FC.ink),
    textTheme: base.textTheme.apply(fontFamily: GoogleFonts.notoSansKr().fontFamily, bodyColor: FC.ink, displayColor: FC.ink),
    iconTheme: const IconThemeData(color: FC.ink, size: 22),
    dividerColor: FC.line,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    snackBarTheme: SnackBarThemeData(
      backgroundColor: FC.ink,
      contentTextStyle: FT.label(FC.onAccent),
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ),
    textSelectionTheme: TextSelectionThemeData(cursorColor: FC.accent, selectionHandleColor: FC.accent, selectionColor: FC.accent.withValues(alpha: 0.22)),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: FC.ink),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? FC.accent : const Color(0xFFDCDCDA)),
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    sliderTheme: base.sliderTheme.copyWith(activeTrackColor: FC.accent, inactiveTrackColor: FC.line, thumbColor: FC.accent, trackHeight: 3, overlayShape: SliderComponentShape.noOverlay),
  );
}
