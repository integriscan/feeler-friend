class Friend {
  final String id;
  String name;
  String relation;
  String face;
  String? style;
  List<String> personality;
  List<String> interests;
  String firstStory;
  bool showAction;
  bool realtime;
  String? lastPreview;
  DateTime? lastMessageAt;
  final DateTime createdAt;

  Friend({
    required this.id,
    required this.name,
    required this.relation,
    required this.face,
    this.style,
    required this.personality,
    required this.interests,
    required this.firstStory,
    required this.showAction,
    required this.realtime,
    this.lastPreview,
    this.lastMessageAt,
    required this.createdAt,
  });

  factory Friend.fromMap(Map<String, dynamic> m) => Friend(
        id: m['id'],
        name: m['name'],
        relation: m['relation'],
        face: m['face'],
        style: m['style'],
        personality: List<String>.from(m['personality'] ?? const []),
        interests: List<String>.from(m['interests'] ?? const []),
        firstStory: m['first_story'] ?? '',
        showAction: m['show_action'] ?? true,
        realtime: m['realtime'] ?? true,
        lastPreview: m['last_preview'],
        lastMessageAt: m['last_message_at'] == null ? null : DateTime.parse(m['last_message_at']).toLocal(),
        createdAt: DateTime.parse(m['created_at']).toLocal(),
      );
}

class ChatMsg {
  final int? id;
  final String role; // user | ai | photo
  final String body;
  final String? photo;
  final DateTime createdAt;
  ChatMsg({this.id, required this.role, required this.body, this.photo, required this.createdAt});
  factory ChatMsg.fromMap(Map<String, dynamic> m) => ChatMsg(
        id: m['id'],
        role: m['role'],
        body: m['body'] ?? '',
        photo: m['photo'],
        createdAt: DateTime.parse(m['created_at']).toLocal(),
      );
}

class Memory {
  final int id;
  final String category;
  String body;
  Memory({required this.id, required this.category, required this.body});
  factory Memory.fromMap(Map<String, dynamic> m) => Memory(id: m['id'], category: m['category'], body: m['body']);
}

class FeedQuestion {
  final int id;
  final String question;
  final String friendId;
  FeedQuestion({required this.id, required this.question, required this.friendId});
  factory FeedQuestion.fromMap(Map<String, dynamic> m) => FeedQuestion(id: m['id'], question: m['question'], friendId: m['friend_id']);
}

class Reaction {
  final String friendId;
  final String body;
  Reaction(this.friendId, this.body);
}

class FeedPost {
  final int id;
  final String body;
  final String? question;
  final String? askerId;
  final DateTime createdAt;
  final List<Reaction> reactions;
  /// 다른 사람에게 공개된 글인지(공개 확인을 통과한 글)
  bool isPublic;
  /// 공개한 글에 다른 사람들이 누른 반응 5종의 수
  final List<int> counts;
  FeedPost({
    required this.id,
    required this.body,
    this.question,
    this.askerId,
    required this.createdAt,
    required this.reactions,
    this.isPublic = false,
    this.counts = const [0, 0, 0, 0, 0],
  });
}

class ChatResult {
  final String? message;
  final List<Memory> memories;
  final int? remaining;
  ChatResult(this.message, this.memories, this.remaining);
}

class LimitReached implements Exception {
  final String kind; // limit | global_limit | paused | suggest_limit
  final String? message;
  LimitReached(this.kind, [this.message]);
}
