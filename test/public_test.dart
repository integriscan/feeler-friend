import 'package:feeler_friend/data/public.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('PublicFriend reads a server row and labels the maker', () {
    final official = PublicFriend.fromMap({
      'id': 'c_yuna', 'official': true, 'name': '유나', 'face': 'harin', 'gender': '여자', 'maker': 'Feeler',
      'oneliner': '맛집 지도를 만드는 게 취미인 동네 친구', 'personality': ['다정한'], 'interests': ['맛집'], 'followers': 3,
    });
    expect(official.madeBy, 'Feeler가 만든 친구');
    expect(official.ownerLabel, 'Feeler 친구');
    expect(official.followers, 3);

    final user = PublicFriend.fromMap({'id': 'x', 'official': false, 'name': '새봄', 'maker': '지우', 'gender': null, 'personality': null});
    expect(user.madeBy, '지우 님이 만든 친구');
    expect(user.ownerLabel, '지우 님의 친구');
    expect(user.gender, '');
    expect(user.personality, isEmpty);
  });

  test('fiveCounts always returns five numbers', () {
    expect(fiveCounts(null), [0, 0, 0, 0, 0]);
    expect(fiveCounts([1, 2]), [1, 2, 0, 0, 0]);
    expect(fiveCounts([1, 2, 3, 4, 5, 6]), [1, 2, 3, 4, 5]);
  });

  test('PublicPost reads reactions from the server row', () {
    final p = PublicPost.fromMap({
      'id': 2, 'author': '지우', 'body': '노을이 예뻤다', 'created_at': '2026-11-29T11:33:04.886076+00:00',
      'question': '오늘 뭐가 좋았어?', 'asker_name': '새봄', 'asker_face': 'harin', 'counts': [1, 0, 0, 1, 0],
      'reactions': [{'name': '새봄', 'face': 'harin', 'body': '*웃으며* 나도 봤어'}],
    });
    expect(p.counts, [1, 0, 0, 1, 0]);
    expect(p.reactions.single.name, '새봄');
    expect(p.askerFace, 'harin');
  });
}
