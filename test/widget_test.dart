import 'package:feeler_friend/data/catalog.dart';
import 'package:feeler_friend/widgets/ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('josa picks particle by final consonant', () {
    expect(josa('하린', '이', '가'), '하린이');
    expect(josa('로운', '은', '는'), '로운은');
    expect(josa('서아', '이', '가'), '서아가');
  });
  test('fillStory picks particles', () {
    expect(fillStory('{f:와} {u:는}', '하린', '꿀'), '하린과 꿀은');
    expect(fillStory('{f:와} {u:는}', '서아', '나'), '서아와 나는');
  });
  test('stripAction removes *action* text', () {
    expect(stripAction('*웃으며* 안녕'), '안녕');
  });
}
