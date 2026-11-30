/// 다른 사람에게 보이는 것(발견 탭의 공개 친구, 공개 피드 글). 전부 서버에서 온다.
/// 서버 함수 friend_discover(), friend_feed_list()
class PublicFriend {
  final String id;
  /// Feeler가 만든 기본 친구(true)인지, 다른 이용자가 공개한 친구(false)인지
  final bool official;
  final String name;
  final String face;
  final String gender;
  final String maker;
  final String intro;
  final List<String> personality;
  final List<String> interests;
  /// 나를 뺀 팔로워 수. 화면은 내가 팔로우했으면 1을 더해 보여 준다.
  final int followers;
  const PublicFriend({
    required this.id,
    required this.official,
    required this.name,
    required this.face,
    required this.gender,
    required this.maker,
    required this.intro,
    required this.personality,
    required this.interests,
    required this.followers,
  });

  factory PublicFriend.fromMap(Map<String, dynamic> m) => PublicFriend(
        id: m['id'] as String,
        official: m['official'] == true,
        name: (m['name'] ?? '') as String,
        face: (m['face'] ?? '') as String,
        gender: (m['gender'] ?? '') as String,
        maker: (m['maker'] ?? '') as String,
        intro: (m['oneliner'] ?? '') as String,
        personality: List<String>.from(m['personality'] ?? const []),
        interests: List<String>.from(m['interests'] ?? const []),
        followers: (m['followers'] ?? 0) as int,
      );

  /// "지우 님이 만든 친구" / "Feeler가 만든 친구"
  String get madeBy => official ? 'Feeler가 만든 친구' : '$maker 님이 만든 친구';
  /// "지우 님의 친구" / "Feeler 친구"
  String get ownerLabel => official ? 'Feeler 친구' : '$maker 님의 친구';
}

/// 글쓴이의 AI 친구가 남긴 반응
class PublicReaction {
  final String name;
  final String face;
  final String body;
  const PublicReaction(this.name, this.face, this.body);
}

/// 다른 사람이 공개한 속마음
class PublicPost {
  final int id;
  final String author;
  final String body;
  final String? question;
  final String? askerName;
  final String? askerFace;
  final DateTime createdAt;
  /// 반응 5종의 수(나를 뺀 수)
  final List<int> counts;
  final List<PublicReaction> reactions;
  const PublicPost({
    required this.id,
    required this.author,
    required this.body,
    this.question,
    this.askerName,
    this.askerFace,
    required this.createdAt,
    required this.counts,
    required this.reactions,
  });

  factory PublicPost.fromMap(Map<String, dynamic> m) => PublicPost(
        id: m['id'] as int,
        author: (m['author'] ?? '') as String,
        body: (m['body'] ?? '') as String,
        question: m['question'] as String?,
        askerName: m['asker_name'] as String?,
        askerFace: m['asker_face'] as String?,
        createdAt: DateTime.parse(m['created_at'] as String).toLocal(),
        counts: fiveCounts(m['counts']),
        reactions: [
          for (final r in (m['reactions'] as List? ?? const []))
            PublicReaction((r['name'] ?? '') as String, (r['face'] ?? '') as String, (r['body'] ?? '') as String),
        ],
      );
}

/// 서버가 준 반응 수를 길이 5로 맞춘다.
List<int> fiveCounts(Object? raw) {
  final l = [for (final x in (raw as List? ?? const [])) (x as num?)?.toInt() ?? 0];
  return [for (var i = 0; i < 5; i++) i < l.length ? l[i] : 0];
}

/// 친구끼리 대화의 한 줄. who: a(내 친구) | b(상대 친구) | me(나)
class DuoLine {
  final String who;
  final String text;
  const DuoLine(this.who, this.text);
  Map<String, String> toJson() => {'who': who, 'text': text};
}

class DuoResult {
  final List<DuoLine> lines;
  final int? remaining;
  const DuoResult(this.lines, this.remaining);
}

/// 공개 확인 결과. public=false면 reason에 이유가 있다.
class PublishResult {
  final bool public;
  final String reason;
  const PublishResult(this.public, this.reason);
}

const reportReasons = ['부적절한 내용이에요', '개인정보가 들어 있어요', '광고·홍보예요', '불쾌하거나 괴롭히는 내용이에요'];
