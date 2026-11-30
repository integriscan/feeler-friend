import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../data/local.dart';
import '../data/models.dart';
import '../data/repo.dart';
import '../data/track.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'all.dart';

/// 사진 받기. 준비된 사진만 보낸다(새로 만들지 않음).
class PhotoScreen extends StatefulWidget {
  final Friend friend;
  const PhotoScreen({super.key, required this.friend});
  @override
  State<PhotoScreen> createState() => _PhotoScreenState();
}

class _PhotoScreenState extends State<PhotoScreen> {
  String place = photoPlaces.first;
  String mood = photoMoods.keys.first;
  String who = '혼자';
  String outfit = '후드티';
  final extra = TextEditingController();
  bool busy = false;
  static const cost = 20;

  Future<void> request() async {
    final shots = shotsByFace[widget.friend.face] ?? const [];
    if (shots.isEmpty) {
      soon(context, '아직 사진이 없어요', '${josa(widget.friend.name, '의', '의')} 사진은 아직 준비되지 않았어요. 베타에서는 준비된 사진이 있는 친구만 사진을 보낼 수 있어요. 코인은 쓰지 않았어요.');
      return;
    }
    if (!await Local.spend(cost, '${josa(widget.friend.name, '에게', '에게')} 사진 받기')) {
      if (mounted) toast(context, '코인이 모자라요. 출석체크로 코인을 받을 수 있어요.');
      return;
    }
    final shot = shots.firstWhere((s) => s.place == place, orElse: () => shots.first);
    setState(() => busy = true);
    try {
      await Repo.i.sendPhoto(widget.friend.id, shot.asset, photoMoods[mood]!);
      Track.event('photo_request', {'place': place, 'mood': mood});
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() => busy = false);
        toast(context, '사진을 받지 못했어요.');
      }
    }
  }

  Widget _pick(String sticker, String title, List<Widget> chips, {String? note}) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CardTitle(sticker, title, trailing: note == null ? null : Text(note, style: FT.caption())),
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 8, children: chips),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final f = widget.friend;
    return GScaffold(
      body: SafeArea(
        child: Column(children: [
          NavHeader('${josa(f.name, '에게', '에게')} 사진 받기'),
          Expanded(
            child: FList(padding: const EdgeInsets.fromLTRB(20, 12, 20, 16), children: [
              Row(children: [
                ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.asset(faceOf(f.face).asset, width: 64, height: 80, fit: BoxFit.cover)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${josa(f.name, '이', '가')} 준비한 사진 중에서 보내 줘요', style: FT.bodyM()),
                    const SizedBox(height: 8),
                    Row(children: [
                      Text('한 장에', style: FT.caption()),
                      const SizedBox(width: 6),
                      const CoinPill(cost),
                      const SizedBox(width: 14),
                      Text('내 코인', style: FT.caption()),
                      const SizedBox(width: 6),
                      ValueListenableBuilder(valueListenable: Local.changed, builder: (_, _, _) => CoinPill(Local.coins)),
                    ]),
                  ]),
                ),
              ]),
              const SizedBox(height: 12),
              _pick('face', '누구를 찍을까?', [
                for (final p in ['혼자', '나랑 같이']) FChip(p == '혼자' ? '${f.name}만' : '${josa(f.name, '이랑', '랑')} 같이', selected: p == who, onTap: () => setState(() => who = p)),
              ]),
              const SizedBox(height: 12),
              _pick('globe', '어디에서?', [for (final p in photoPlaces) FChip(p, selected: p == place, onTap: () => setState(() => place = p))]),
              const SizedBox(height: 12),
              _pick('palette', '어떤 옷?', [
                for (final p in ['교복', '후드티', '원피스', '정장', '잠옷', '운동복']) FChip(p, selected: p == outfit, onTap: () => setState(() => outfit = p)),
              ]),
              const SizedBox(height: 12),
              _pick('heart', '어떤 기분?', [for (final p in photoMoods.keys) FChip(p, selected: p == mood, onTap: () => setState(() => mood = p))]),
              const SizedBox(height: 24),
              CardTitle('pencil', '더 바라는 점', trailing: Text('선택', style: FT.caption())),
              const SizedBox(height: 10),
              TextField(controller: extra, maxLength: 50, style: FT.body(), decoration: fDeco(hint: '예: 창가에서 책 읽는 모습')),
              const SizedBox(height: 20),
              const NoteBox('사진은 채팅방에 말풍선으로 와요. 폭력적·성적·차별적인 사진은 만들지 않아요. 받은 사진은 30일 동안 보관해요. 베타에서는 준비된 사진 중에서 보내 주고, 옷·같이 찍기·바라는 점은 아직 반영되지 않아요.',
                  sticker: 'polaroid'),
            ]),
          ),
          Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 16), child: FButton('사진 받기', busy: busy, onTap: request)),
        ]),
      ),
    );
  }
}
