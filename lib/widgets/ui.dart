import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/catalog.dart';
import '../theme.dart';
import 'ph.dart';

export 'ph.dart';

/// "클린" 공용 부품. 흰 바탕, 얇은 선, 선 아이콘. 그림자·그라데이션·장식은 쓰지 않는다.
/// (이름은 예전 "젤리 팝" 부품과 같게 두어 화면 코드를 그대로 쓴다.)

Route<T> slide<T>(Widget page) => CupertinoPageRoute<T>(builder: (_) => page);

const _ic = <String, IconData>{
  'bag': Ph.shoppingBag,
  'bell': Ph.bell,
  'book': Ph.bookOpen,
  'bubble': Ph.chatCircle,
  'bulb': Ph.lightbulb,
  'calendar': Ph.calendarCheck,
  'camera': Ph.camera,
  'chat': Ph.chatCircle,
  'chest': Ph.gift,
  'clock': Ph.clock,
  'coin': Ph.coinVerticalFill,
  'coins3': Ph.coinsFill,
  'coinstack': Ph.coinsFill,
  'compass': Ph.compass,
  'crown': Ph.crown,
  'diary': Ph.notebook,
  'document': Ph.fileText,
  'drawer': Ph.archive,
  'exit': Ph.signOut,
  'face': Ph.smiley,
  'flame': Ph.fire,
  'gear': Ph.gearSix,
  'gift': Ph.gift,
  'globe': Ph.globe,
  'grid': Ph.userCircle,
  'heart': Ph.heart,
  'home': Ph.house,
  'key': Ph.key,
  'letter': Ph.envelopeSimple,
  'lock': Ph.lockSimple,
  'megaphone': Ph.megaphone,
  'mic': Ph.microphone,
  'moon': Ph.moon,
  'palette': Ph.palette,
  'pencil': Ph.pencilSimple,
  'phone': Ph.phone,
  'polaroid': Ph.image,
  'pouch': Ph.wallet,
  'receipt': Ph.receipt,
  'rocket': Ph.users,
  'search': Ph.magnifyingGlass,
  'shield': Ph.shieldCheck,
  'sparkle': Ph.sparkle,
  'speaker': Ph.speakerHigh,
  'thumb': Ph.thumbsUp,
  'ticket': Ph.ticket,
  'trash': Ph.trash,
  'wand': Ph.magicWand,
};

/// 고른 탭에 쓰는 채운 아이콘
const _icFill = <String, IconData>{
  'home': Ph.houseFill,
  'chat': Ph.chatCircleFill,
  'compass': Ph.compassFill,
  'diary': Ph.notebookFill,
  'grid': Ph.userCircleFill,
  'heart': Ph.heartFill,
  'thumb': Ph.thumbsUpFill,
};

/// 이름으로 선 아이콘을 얻는다.
IconData icOf(String name, {bool fill = false}) => (fill ? _icFill[name] : null) ?? _ic[name] ?? Ph.circle;

/// 머티리얼 아이콘으로 들어온 것도 같은 선 아이콘으로 맞춘다.
IconData _ph(IconData i) {
  if (i == Icons.chevron_left_rounded) return Ph.caretLeft;
  if (i == Icons.chevron_right_rounded) return Ph.caretRight;
  if (i == Icons.add_rounded) return Ph.plus;
  if (i == Icons.close_rounded) return Ph.x;
  if (i == Icons.more_horiz_rounded) return Ph.dotsThree;
  return i;
}

/// 선 아이콘. size는 자리 크기이고 아이콘은 그보다 조금 작게 그린다(예전 스티커 자리에 그대로 들어간다).
class Stk extends StatelessWidget {
  final String name;
  final double size;
  final Color? color;
  final bool fill;
  const Stk(this.name, {super.key, this.size = 28, this.color, this.fill = false});
  @override
  Widget build(BuildContext context) {
    final coin = name.startsWith('coin');
    final s = (size * (coin ? 0.86 : 0.74)).clamp(14.0, 26.0);
    return SizedBox(
      width: math.min(size, 40),
      height: math.min(size, 40),
      child: Center(child: Icon(icOf(name, fill: fill), size: s, color: color ?? (coin ? FC.lemon : IconTheme.of(context).color))),
    );
  }
}

/// 납작한 판. onTap이 있으면 누를 때 살짝 흐려진다. (lip·lipColor·gloss는 쓰지 않는다.)
class Lip extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final Gradient? gradient;
  final Color lipColor;
  final Color? borderColor;
  final double borderWidth;
  final double radius;
  final double lip;
  final EdgeInsetsGeometry padding;
  final double? height;
  final AlignmentGeometry? alignment;
  final bool expand;
  final bool gloss;
  const Lip({
    super.key,
    required this.child,
    this.onTap,
    this.color = FC.card,
    this.gradient,
    this.lipColor = FC.lip,
    this.borderColor = FC.line,
    this.borderWidth = 1,
    this.radius = 16,
    this.lip = 0,
    this.padding = EdgeInsets.zero,
    this.height,
    this.alignment,
    this.expand = false,
    this.gloss = false,
  });
  @override
  State<Lip> createState() => _LipState();
}

class _LipState extends State<Lip> {
  bool down = false;
  @override
  Widget build(BuildContext context) {
    final w = widget;
    final r = w.radius >= 100 ? w.radius : math.min(w.radius, 16.0);
    final g = w.gradient;
    final fill = g is LinearGradient ? g.colors.first : w.color;
    final body = AnimatedOpacity(
      duration: const Duration(milliseconds: 90),
      opacity: down ? 0.6 : 1,
      child: Container(
        width: w.expand ? double.infinity : null,
        height: w.height,
        alignment: w.alignment,
        padding: w.padding,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(r),
          border: (w.borderColor == null || w.borderWidth == 0) ? null : Border.all(color: w.borderColor!, width: 1),
        ),
        child: w.child,
      ),
    );
    if (w.onTap == null) return body;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => down = true),
      onTapCancel: () => setState(() => down = false),
      onTapUp: (_) => setState(() => down = false),
      onTap: w.onTap,
      child: body,
    );
  }
}

/// 큰 버튼. 기본은 대표 색, secondary는 흰 바탕에 선.
class FButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool secondary;
  final bool busy;
  final bool danger;
  final String? sticker;
  final double height;
  const FButton(this.label, {super.key, this.onTap, this.secondary = false, this.busy = false, this.danger = false, this.sticker, this.height = 52});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !busy;
    Widget text(Color c) => Text(label, style: FT.button(c), maxLines: 1, overflow: TextOverflow.ellipsis);
    const pad = EdgeInsets.symmetric(horizontal: 16);
    if (secondary) {
      return Lip(onTap: enabled ? onTap : null, expand: true, height: height, radius: 14, borderColor: const Color(0xFFDCDCDA), alignment: Alignment.center, padding: pad, child: text(FC.ink));
    }
    if (!enabled && !busy) {
      return Lip(expand: true, height: height, radius: 14, color: const Color(0xFFEDEDEB), borderColor: null, alignment: Alignment.center, padding: pad, child: text(FC.muted));
    }
    return Lip(
      onTap: enabled ? onTap : null,
      expand: true,
      height: height,
      radius: 14,
      color: danger ? FC.danger : FC.accent,
      borderColor: null,
      alignment: Alignment.center,
      padding: pad,
      child: busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: FC.onAccent)) : text(FC.onAccent),
    );
  }
}

/// 누르면 살짝 흐려진다(카드 전체를 누를 때).
class _Press extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const _Press({required this.child, this.onTap});
  @override
  State<_Press> createState() => _PressState();
}

class _PressState extends State<_Press> {
  bool down = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.onTap == null ? null : (_) => setState(() => down = true),
        onTapCancel: () => setState(() => down = false),
        onTapUp: (_) => setState(() => down = false),
        onTap: widget.onTap,
        child: AnimatedOpacity(opacity: down ? 0.6 : 1, duration: const Duration(milliseconds: 90), child: widget.child),
      );
}

class Pressable extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  const Pressable({super.key, required this.child, this.onTap});
  @override
  Widget build(BuildContext context) => _Press(onTap: onTap, child: child);
}

/// 고르면 대표 색 옅은 면과 테두리로 바뀌는 알약
class FChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  const FChip(this.label, {super.key, this.selected = false, this.onTap});
  @override
  Widget build(BuildContext context) => Lip(
        onTap: onTap,
        radius: 999,
        color: selected ? FC.accentSoft : FC.card,
        borderColor: selected ? FC.accent : const Color(0xFFDCDCDA),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        child: Text(label, style: FT.label(selected ? FC.accentInk : FC.ink2).copyWith(fontWeight: selected ? FontWeight.w600 : FontWeight.w500)),
      );
}

class AiBadge extends StatelessWidget {
  const AiBadge({super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(color: FC.soft, borderRadius: BorderRadius.circular(4)),
        child: Text('AI', style: FT.caption(FC.ink2).copyWith(fontSize: 10, height: 1.2, fontWeight: FontWeight.w600, letterSpacing: 0.2)),
      );
}

class FaceAvatar extends StatelessWidget {
  final String face;
  final double size;
  final double? radius;
  const FaceAvatar(this.face, {super.key, this.size = 40, this.radius});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius ?? size / 2),
        child: Image.asset(faceOf(face).asset, width: size, height: size, fit: BoxFit.cover),
      );
}

/// 아바타 둘레. 장식 테는 없애고 그대로 보여 준다.
class AvatarRing extends StatelessWidget {
  final Widget child;
  final double width;
  const AvatarRing({super.key, required this.child, this.width = 3});
  @override
  Widget build(BuildContext context) => child;
}

/// 사진 틀. 테두리 없이 모서리만 둥글린다.
class HoloFrame extends StatelessWidget {
  final Widget child;
  final double radius;
  final double width;
  const HoloFrame({super.key, required this.child, this.radius = 26, this.width = 4});
  @override
  Widget build(BuildContext context) => ClipRRect(borderRadius: BorderRadius.circular(math.min(radius, 16)), child: child);
}

/// 머리줄의 아이콘 버튼(뒤로, 닫기, 검색 등). 테두리 없이 아이콘만.
class RoundBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final String? sticker;
  final Color? color;
  const RoundBtn(this.icon, {super.key, this.onTap, this.size = 40, this.sticker, this.color});
  @override
  Widget build(BuildContext context) => _Press(
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Center(child: Icon(sticker != null ? icOf(sticker!) : _ph(icon), size: 24, color: color ?? FC.ink)),
        ),
      );
}

class NavHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final Color? color;
  const NavHeader(this.title, {super.key, this.trailing, this.color});
  @override
  Widget build(BuildContext context) => Container(
        color: color,
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(children: [
          SizedBox(width: 52, child: Align(alignment: Alignment.centerLeft, child: RoundBtn(Icons.chevron_left_rounded, onTap: () => Navigator.of(context).maybePop()))),
          Expanded(child: Text(title, textAlign: TextAlign.center, style: FT.heading(), maxLines: 1, overflow: TextOverflow.ellipsis)),
          SizedBox(width: 52, child: trailing),
        ]),
      );
}

class FCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final Color? border;
  final double lip;
  final double radius;
  const FCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color = FC.card, this.border, this.lip = 0, this.radius = 16});
  @override
  Widget build(BuildContext context) => Lip(expand: true, radius: radius, color: color, borderColor: border ?? FC.line, padding: padding, child: child);
}

/// 줄 목록을 한 묶음으로 보여 준다.
class FGroup extends StatelessWidget {
  final List<Widget> children;
  const FGroup({super.key, required this.children});
  @override
  Widget build(BuildContext context) => FCard(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1, thickness: 1, indent: 16, endIndent: 16, color: FC.line),
            children[i],
          ],
        ]),
      );
}

class SoonBadge extends StatelessWidget {
  const SoonBadge({super.key});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(color: FC.soft, borderRadius: BorderRadius.circular(4)),
        child: Text('곧 열려요', style: FT.caption(FC.muted).copyWith(fontSize: 11, fontWeight: FontWeight.w500)),
      );
}

/// 아이콘은 이름(String)이나 IconData.
class ListRowTile extends StatelessWidget {
  final Object icon;
  final String label;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool soon;
  const ListRowTile(this.icon, this.label, {super.key, this.onTap, this.trailing, this.soon = false});
  @override
  Widget build(BuildContext context) => _Press(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(children: [
            Icon(icon is String ? icOf(icon as String) : icon as IconData, size: 22, color: FC.ink),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: FT.body())),
            if (soon) const SoonBadge(),
            trailing ?? const Icon(Ph.caretRight, size: 16, color: FC.muted),
          ]),
        ),
      );
}

class StyleCard extends StatelessWidget {
  final String title;
  final String desc;
  final bool selected;
  final VoidCallback onTap;
  final String? sticker;
  const StyleCard({super.key, required this.title, required this.desc, required this.selected, required this.onTap, this.sticker});
  @override
  Widget build(BuildContext context) => _Press(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: FC.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? FC.accent : FC.line, width: selected ? 1.5 : 1),
          ),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: FT.bodyM()),
                const SizedBox(height: 2),
                Text(desc, style: FT.caption(FC.ink2)),
              ]),
            ),
            Icon(selected ? Ph.checkCircleFill : Ph.circle, color: selected ? FC.accent : const Color(0xFFD4D4D2), size: 22),
          ]),
        ),
      );
}

/// 작은 꼬리표(추천, 예시 등). 기울이지 않는다.
class Ribbon extends StatelessWidget {
  final String text;
  final Color color;
  final Color textColor;
  const Ribbon(this.text, {super.key, this.color = FC.accent, this.textColor = Colors.white});
  @override
  Widget build(BuildContext context) {
    final point = color == FC.accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: point ? FC.accentSoft : FC.soft, borderRadius: BorderRadius.circular(4)),
      child: Text(text, style: FT.caption(point ? FC.accentInk : FC.ink2).copyWith(fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}

/// 예전 테두리 글자 자리. 이제 테두리 없이 글자만 쓴다.
class OutlinedText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final Color stroke;
  final double strokeWidth;
  const OutlinedText(this.text, {super.key, required this.style, this.stroke = Colors.white, this.strokeWidth = 0});
  @override
  Widget build(BuildContext context) => Text(text, style: style);
}

class SectionTitle extends StatelessWidget {
  final String text;
  final String? sticker;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.sticker, this.trailing});
  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: Text(text, style: FT.sub())),
        ?trailing,
      ]);
}

/// 얇은 진행 막대
class JellyBar extends StatelessWidget {
  final double value;
  final Gradient gradient;
  final double height;
  const JellyBar(this.value, {super.key, this.gradient = FC.pinkGrad, this.height = 4});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: Container(
          height: 4,
          color: FC.line,
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(widthFactor: value.clamp(0.0, 1.0), child: Container(color: FC.accent)),
          ),
        ),
      );
}

// ---------- 바탕 ----------

/// 무늬 없는 단색 바탕.
class PatternBg extends StatelessWidget {
  final bool dark;
  final bool quiet;
  const PatternBg({super.key, this.dark = false, this.quiet = false});
  @override
  Widget build(BuildContext context) => ColoredBox(color: dark ? FC.navy : FC.bg);
}

/// 화면 틀. Scaffold 대신 쓴다. dark는 통화 화면.
class GScaffold extends StatelessWidget {
  final Widget body;
  final Widget? bottomNavigationBar;
  final Color? backgroundColor;
  final bool dark;
  final bool quiet;
  const GScaffold({super.key, required this.body, this.bottomNavigationBar, this.backgroundColor, this.dark = false, this.quiet = false});
  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? (dark ? FC.navy : FC.bg);
    final darkBg = dark || bg.computeLuminance() < 0.3;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: darkBg ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(backgroundColor: bg, bottomNavigationBar: bottomNavigationBar, body: body),
    );
  }
}

// ---------- 시트·알림 ----------

Future<T?> showFSheet<T>(BuildContext context, {required String title, required Widget Function(BuildContext) builder, String? sticker}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.4),
    builder: (ctx) => Container(
      decoration: const BoxDecoration(color: FC.card, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      child: SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 8),
          Container(width: 36, height: 4, decoration: BoxDecoration(color: const Color(0xFFDCDCDA), borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 18),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: Text(title, style: FT.sub(), textAlign: TextAlign.center)),
          const SizedBox(height: 12),
          Flexible(child: builder(ctx)),
        ]),
      ),
    ),
  );
}

Future<bool> confirm(BuildContext context, String title, String body, {String ok = '확인', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.4),
    builder: (ctx) => Dialog(
      backgroundColor: FC.card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 36),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 26, 20, 18),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(title, style: FT.sub(), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(body, style: FT.body(FC.ink2), textAlign: TextAlign.center),
          const SizedBox(height: 22),
          Row(children: [
            Expanded(child: FButton('취소', secondary: true, height: 48, onTap: () => Navigator.pop(ctx, false))),
            const SizedBox(width: 8),
            Expanded(child: FButton(ok, danger: danger, height: 48, onTap: () => Navigator.pop(ctx, true))),
          ]),
        ]),
      ),
    ),
  );
  return r ?? false;
}

void toast(BuildContext context, String msg) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(msg)));

/// *행동 묘사*를 별표 없이 옅은 색으로 보여 준다. 행동 묘사를 끈 친구는 빼고 보여 준다.
class ActionText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final Color actionColor;
  final bool showAction;
  const ActionText(this.text, {super.key, required this.style, required this.actionColor, this.showAction = true});

  @override
  Widget build(BuildContext context) {
    final spans = <TextSpan>[];
    final re = RegExp(r'\*([^*]+)\*');
    var last = 0;
    for (final m in re.allMatches(text)) {
      if (m.start > last) spans.add(TextSpan(text: text.substring(last, m.start)));
      if (showAction) spans.add(TextSpan(text: m.group(1), style: TextStyle(color: actionColor)));
      last = m.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
    return Text.rich(TextSpan(style: style, children: spans));
  }
}

String stripAction(String s) => s.replaceAll(RegExp(r'\*[^*]*\*'), '').replaceAll(RegExp(r'\s+'), ' ').trim();

class EmptyNote extends StatelessWidget {
  final String title;
  final String body;
  final Widget? action;
  final String sticker;
  const EmptyNote(this.title, this.body, {super.key, this.action, this.sticker = 'letter'});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icOf(sticker), size: 32, color: FC.muted),
          const SizedBox(height: 14),
          Text(title, style: FT.heading(), textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(body, style: FT.label(FC.muted), textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: 18), action!],
        ]),
      );
}

/// 받침에 맞는 조사. josa('하린','이','가') → '하린이'
String josa(String word, String withBatchim, String without) {
  if (word.isEmpty) return word + without;
  final c = word.codeUnitAt(word.length - 1);
  if (c < 0xAC00 || c > 0xD7A3) return word + without;
  return word + (((c - 0xAC00) % 28) != 0 ? withBatchim : without);
}

ImageFilter blur(double s) => ImageFilter.blur(sigmaX: s, sigmaY: s);

/// 블루미에 있지만 베타에서 아직 열리지 않은 기능을 눌렀을 때
Future<void> soon(BuildContext context, String title, String body) => showFSheet(context,
    title: title,
    builder: (ctx) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(body, style: FT.body(FC.ink2), textAlign: TextAlign.center),
            const SizedBox(height: 24),
            FButton('확인', onTap: () => Navigator.pop(ctx)),
          ]),
        ));

// ---------- 로고·작은 버튼·선택 막대 ----------

/// Feeler 워드마크. 글자만 쓴다.
class FeelerLogo extends StatelessWidget {
  final double size;
  final Color fill;
  final Color stroke;
  final Color lip;
  const FeelerLogo({super.key, this.size = 24, this.fill = FC.accent, this.stroke = Colors.white, this.lip = FC.accent});
  @override
  Widget build(BuildContext context) => Text('Feeler', style: FT.logo(fill).copyWith(fontSize: size, height: 1.15, letterSpacing: -size * 0.045));
}

/// 낮은 버튼(카드 안에서 쓰는 보조 동작). primary는 대표 색.
class MiniBtn extends StatelessWidget {
  final String label;
  final String? sticker;
  final VoidCallback? onTap;
  final bool primary;
  final bool expand;
  const MiniBtn(this.label, {super.key, this.sticker, this.onTap, this.primary = false, this.expand = false});
  @override
  Widget build(BuildContext context) => Lip(
        onTap: onTap,
        expand: expand,
        height: 36,
        radius: 10,
        color: primary ? FC.accent : FC.card,
        borderColor: primary ? null : const Color(0xFFDCDCDA),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: FT.label(primary ? FC.onAccent : FC.ink).copyWith(fontWeight: FontWeight.w600)),
      );
}

/// 둘 중 하나 고르는 막대
class Seg extends StatelessWidget {
  final List<String> options;
  final String value;
  final ValueChanged<String> onChanged;
  final bool expand;
  const Seg({super.key, required this.options, required this.value, required this.onChanged, this.expand = false});
  @override
  Widget build(BuildContext context) {
    Widget item(String o) {
      final on = o == value;
      final w = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(o),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          alignment: expand ? Alignment.center : null,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: on ? FC.card : FC.card.withValues(alpha: 0),
            borderRadius: BorderRadius.circular(8),
            boxShadow: on ? [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 4, offset: const Offset(0, 1))] : const [],
          ),
          child: Text(o, style: FT.label(on ? FC.ink : FC.muted).copyWith(fontWeight: on ? FontWeight.w600 : FontWeight.w500)),
        ),
      );
      return expand ? Expanded(child: w) : w;
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: FC.soft, borderRadius: BorderRadius.circular(10)),
      child: Row(mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min, children: [for (final o in options) item(o)]),
    );
  }
}

/// 숫자에 쉼표: 12000 → 12,000
String comma(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

// ---------- 채팅 부품 ----------

/// 말풍선. me면 옅은 로즈(오른쪽), 아니면 옅은 회색(왼쪽). 테두리·그림자 없음.
class BubbleBox extends StatelessWidget {
  final Widget child;
  final bool me;
  final Color? color;
  final double maxWidth;
  final EdgeInsets padding;
  const BubbleBox({super.key, required this.child, this.me = false, this.color, this.maxWidth = 264, this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 10)});
  @override
  Widget build(BuildContext context) => Container(
        constraints: BoxConstraints(maxWidth: maxWidth),
        padding: padding,
        decoration: BoxDecoration(
          color: me ? FC.accentSoft : (color ?? FC.soft),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(me ? 18 : 4),
            topRight: Radius.circular(me ? 4 : 18),
            bottomLeft: const Radius.circular(18),
            bottomRight: const Radius.circular(18),
          ),
        ),
        child: child,
      );
}

/// 채팅 입력 줄. 글이 있으면 보내기 버튼, 없으면 idleAction을 보여 준다.
class ChatBar extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onSend;
  final Widget? leading;
  final Widget? fieldTrailing;
  final Widget? idleAction;
  final int? maxLength;
  const ChatBar({super.key, required this.controller, required this.hint, required this.onSend, this.leading, this.fieldTrailing, this.idleAction, this.maxLength});
  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(color: FC.card, border: Border(top: BorderSide(color: FC.line, width: 1))),
        padding: EdgeInsets.fromLTRB(10, 8, 10, 8 + MediaQuery.of(context).padding.bottom),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          if (leading != null) ...[leading!, const SizedBox(width: 4)],
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 40),
              decoration: BoxDecoration(color: FC.soft, borderRadius: BorderRadius.circular(20)),
              padding: const EdgeInsets.only(left: 14, right: 4),
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: maxLength,
                    style: FT.body(),
                    textInputAction: TextInputAction.send,
                    onSubmitted: onSend,
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 9),
                      border: InputBorder.none,
                      counterText: '',
                      hintText: hint,
                      hintStyle: FT.body(FC.muted),
                    ),
                  ),
                ),
                ?fieldTrailing,
              ]),
            ),
          ),
          const SizedBox(width: 8),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (_, v, _) {
              final has = v.text.trim().isNotEmpty;
              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 150),
                transitionBuilder: (c, a) => FadeTransition(opacity: a, child: c),
                child: (has || idleAction == null)
                    ? KeyedSubtree(
                        key: const ValueKey('send'),
                        child: _Press(
                          onTap: () => onSend(controller.text),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(color: has ? FC.accent : const Color(0xFFDCDCDA), shape: BoxShape.circle),
                            child: const Icon(Ph.arrowUpBold, size: 18, color: Colors.white),
                          ),
                        ),
                      )
                    : KeyedSubtree(key: const ValueKey('idle'), child: idleAction!),
              );
            },
          ),
        ]),
      );
}

/// 화면 위 흰 머리줄(상태 표시줄까지 덮는다). 채팅방처럼 버튼이 여러 개일 때.
class TopBar extends StatelessWidget {
  final List<Widget> children;
  const TopBar({super.key, required this.children});
  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(color: FC.card, border: Border(bottom: BorderSide(color: FC.line, width: 1))),
        padding: EdgeInsets.fromLTRB(6, MediaQuery.of(context).padding.top + 4, 6, 6),
        child: Row(children: children),
      );
}

/// 고르는 목록의 한 줄(시트 안에서 친구 고르기 등)
class PickRow extends StatelessWidget {
  final Widget leading;
  final String title;
  final String? sub;
  final bool selected;
  final Widget? trailing;
  final VoidCallback onTap;
  const PickRow({super.key, required this.leading, required this.title, this.sub, this.selected = false, this.trailing, required this.onTap});
  @override
  Widget build(BuildContext context) => _Press(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(children: [
            leading,
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: FT.bodyM()),
                if (sub != null) Text(sub!, style: FT.caption(FC.ink2)),
              ]),
            ),
            trailing ?? (selected ? const Icon(Ph.checkBold, color: FC.accent, size: 20) : const SizedBox(width: 20)),
          ]),
        ),
      );
}

/// 안내 글 상자(잠금, 베타 안내 등)
class NoteBox extends StatelessWidget {
  final String text;
  final String sticker;
  final Color? color;
  const NoteBox(this.text, {super.key, this.sticker = 'lock', this.color});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(color: color ?? FC.soft, borderRadius: BorderRadius.circular(12)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(padding: EdgeInsets.only(top: 1), child: Icon(Ph.info, size: 15, color: FC.muted)),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: FT.caption(FC.ink2))),
        ]),
      );
}

/// 글 입력 칸 꾸밈(시트·폼 공통)
InputDecoration fDeco({String? hint, Color fill = FC.soft}) => InputDecoration(
      hintText: hint,
      hintStyle: FT.body(FC.muted),
      counterText: '',
      filled: true,
      fillColor: fill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.transparent, width: 1)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: FC.accent, width: 1.5)),
    );

/// 카드 안 제목 줄: 제목 + 오른쪽 동작
class CardTitle extends StatelessWidget {
  final String sticker;
  final String title;
  final Widget? trailing;
  const CardTitle(this.sticker, this.title, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: Text(title, style: FT.bodyM())),
        ?trailing,
      ]);
}

/// 작은 글자 동작(고치기, 복원 등)
class TextAct extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onTap;
  const TextAct(this.label, {super.key, this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) => _Press(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Text(label, style: FT.label(FC.ink2).copyWith(fontWeight: FontWeight.w600, decoration: TextDecoration.underline, decorationColor: const Color(0xFFC8C8C6))),
        ),
      );
}

/// 예전에는 목록 위쪽을 흐렸다. 흰 바탕에서는 필요 없어 그대로 돌려준다.
class FadeTop extends StatelessWidget {
  final Widget child;
  final double height;
  const FadeTop({super.key, required this.child, this.height = 14});
  @override
  Widget build(BuildContext context) => child;
}

/// 화면 본문 목록. safeBottom이면 홈 막대 높이만큼 아래 여백을 둔다.
class FList extends StatelessWidget {
  final EdgeInsets padding;
  final List<Widget> children;
  final ScrollController? controller;
  final bool safeBottom;
  const FList({super.key, required this.padding, required this.children, this.controller, this.safeBottom = false});
  @override
  Widget build(BuildContext context) => ListView(
        controller: controller,
        padding: padding.copyWith(bottom: padding.bottom + (safeBottom ? MediaQuery.paddingOf(context).bottom : 0)),
        children: children,
      );
}
