/// 서버 주소와 공개 키는 저장소에 넣지 않는다. 실행할 때 넣는다:
/// flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_KEY=...
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseKey = String.fromEnvironment('SUPABASE_KEY');
const appVersionLabel = 'Feeler 친구 beta 1.0.0';
const privacyUrl = 'https://feeler.kr/privacy.html';
