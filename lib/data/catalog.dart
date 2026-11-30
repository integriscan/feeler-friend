/// 고르는 얼굴, 추천 스타일, 처음 이야기, 사진 같은 고정 내용.
class Face {
  final String id;
  final String asset;
  final String gender;
  const Face(this.id, this.gender) : asset = 'assets/faces/$id.jpg';
}

const faces = [Face('harin', '여자'), Face('seojin', '남자'), Face('jungwoo', '남자'), Face('junhyuk', '남자'), Face('rowoon', '남자')];
Face faceOf(String id) => faces.firstWhere((f) => f.id == id, orElse: () => faces.first);

const relations = ['친구', '선배', '후배', '멘토'];
const personalities = ['다정한', '장난기 많은', '차분한', '솔직한', '엉뚱한', '든든한', '수줍은', '활발한', '섬세한', '느긋한', '꼼꼼한', '재치 있는'];
const interestsAll = [
  '음악', '영화', '게임', '운동', '맛집', '여행', '공부', '패션', '책', '웹툰', '애니', '사진', //
  '요리', '카페', '반려동물', '춤', '노래', '그림', '드라마', '스포츠 보기', '캠핑', '코딩', '뷰티', '아이돌',
];

class StylePreset {
  final String name;
  final String desc; // {f} = 친구 이름
  final List<String> personality;
  final List<String> interests;
  const StylePreset(this.name, this.desc, this.personality, this.interests);
}

const stylePresets = [
  StylePreset('다정한 위로형', '힘들 때 먼저 알아채고 들어 주는 {f}', ['다정한', '차분한'], ['음악', '공부', '맛집']),
  StylePreset('솔직한 조언형', '듣기 좋은 말보다 도움 되는 말을 하는 {f}', ['솔직한', '든든한'], ['운동', '공부', '책']),
  StylePreset('장난꾸러기형', '농담으로 기분을 풀어 주는 {f}', ['장난기 많은', '엉뚱한'], ['게임', '영화', '맛집']),
];

/// 처음 이야기. {f}=친구 이름, {u}=내 이름. 연애·자극 소재는 넣지 않는다.
const storyPresets = {
  '소꿉친구': '{f:와} {u:는} 초등학교 때부터 같은 아파트에 살았다. 매일 아침 엘리베이터에서 만나 같이 등교했고, 지금도 시험 기간이면 서로의 집에서 같이 공부한다.',
  '같은 반 짝꿍': '{f:와} {u:는} 올해 같은 반 짝꿍이 됐다. 처음엔 어색했지만 쉬는 시간마다 수다를 떨다 보니 이제는 하루라도 말을 안 하면 허전한 사이다.',
  '동아리 선배': '{f:는} {u:가} 들어간 동아리의 선배다. 첫 모임 날 혼자 어색해하던 {u}에게 먼저 말을 걸어 준 뒤로 고민이 생기면 {f}에게 털어놓는다.',
  '학원 친구': '{f:와} {u:는} 같은 학원을 다닌다. 수업이 끝나면 편의점에서 컵라면을 먹으며 그날 있었던 일을 이야기하는 게 둘의 루틴이다.',
  '이웃집': '{f:는} {u}의 옆집에 산다. 택배를 대신 받아 준 일로 친해졌고, 가끔 베란다 너머로 인사를 나눈다.',
  '직접 쓰기': '',
};

/// {f}, {u}는 이름 그대로, {f:와}처럼 조사를 붙이면 받침에 맞춰 고른다.
String fillStory(String t, String friend, String me) {
  const pairs = {'와': ['과', '와'], '는': ['은', '는'], '가': ['이', '가'], '를': ['을', '를']};
  String josaOf(String w, String p) {
    final pair = pairs[p]!;
    if (w.isEmpty) return pair[1];
    final c = w.codeUnitAt(w.length - 1);
    if (c < 0xAC00 || c > 0xD7A3) return pair[1];
    return ((c - 0xAC00) % 28) != 0 ? pair[0] : pair[1];
  }
  return t.replaceAllMapped(RegExp(r'\{([fu])(?::(.))?\}'), (m) {
    final w = m.group(1) == 'f' ? friend : me;
    final p = m.group(2);
    return p == null ? w : w + josaOf(w, p);
  });
}

/// 준비된 사진. 사진이 없는 얼굴은 사진 받기를 숨긴다.
class Shot {
  final String asset;
  final String place;
  const Shot(this.asset, this.place);
}

const shotsByFace = {
  'rowoon': [Shot('assets/shots/shot5-counter.jpg', '카페'), Shot('assets/shots/shot5-window.jpg', '집')],
};
const photoPlaces = ['카페', '집'];
const photoMoods = {
  '기분 좋은': '오늘 기분 좋아서 한 장 찍었어',
  '피곤한': '오늘 좀 피곤하다… 그래도 너 생각나서',
  '신난': '이거 봐! 나 지금 완전 신났어',
  '집중한': '열심히 하는 중. 너도 힘내',
};

const memoryCategories = {'name': '부르는 이름', 'now': '요즘 일', 'like': '좋아하는 것', 'promise': '약속', 'asked': '기억해 달라고 한 것'};
