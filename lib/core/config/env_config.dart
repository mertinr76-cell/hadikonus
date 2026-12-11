import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Uygulamanın dışarıdan aldığı adres ve anahtarlar.
///
/// Önce derleme sırasında verilen değer okunur (`--dart-define` veya
/// `--dart-define-from-file`). O boşsa `.env.example` içindeki satıra bakılır.
/// Gerçek anahtarlar `.env` dosyasına yazılır ve depoya girmez.
class EnvConfig {
  const EnvConfig({
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    required this.agoraAppId,
  });

  static const empty = EnvConfig(
    supabaseUrl: '',
    supabaseAnonKey: '',
    agoraAppId: '',
  );

  static const urlFromDefine = String.fromEnvironment('SUPABASE_URL');
  static const anonKeyFromDefine = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const agoraFromDefine = String.fromEnvironment('AGORA_APP_ID');

  final String supabaseUrl;
  final String supabaseAnonKey;
  final String agoraAppId;

  bool get isSupabaseConfigured {
    final url = supabaseUrl.trim();
    final key = supabaseAnonKey.trim();
    if (url.isEmpty || key.isEmpty) {
      return false;
    }
    if (url.contains('YOUR_') || key.contains('YOUR_')) {
      return false;
    }
    final parsed = Uri.tryParse(url);
    if (parsed == null || !parsed.hasScheme || parsed.host.isEmpty) {
      return false;
    }
    return parsed.scheme == 'https' || parsed.scheme == 'http';
  }

  bool get isAgoraConfigured {
    final appId = agoraAppId.trim();
    return appId.isNotEmpty && !appId.contains('YOUR_');
  }

  static String pick(String fromDefine, String? fromFile) {
    final define = fromDefine.trim();
    if (define.isNotEmpty) {
      return define;
    }
    return (fromFile ?? '').trim();
  }

  static Future<EnvConfig> load() async {
    try {
      await dotenv.load(fileName: '.env.example', isOptional: true);
    } on Object {
      // Örnek dosya okunamazsa uygulama yine açılır.
    }

    String? fileValue(String key) {
      if (!dotenv.isInitialized) {
        return null;
      }
      return dotenv.maybeGet(key);
    }

    return EnvConfig(
      supabaseUrl: pick(urlFromDefine, fileValue('SUPABASE_URL')),
      supabaseAnonKey: pick(anonKeyFromDefine, fileValue('SUPABASE_ANON_KEY')),
      agoraAppId: pick(agoraFromDefine, fileValue('AGORA_APP_ID')),
    );
  }
}
