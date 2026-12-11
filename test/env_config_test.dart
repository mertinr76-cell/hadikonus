import 'package:flutter_test/flutter_test.dart';
import 'package:hadikonus/core/config/env_config.dart';

void main() {
  test('derleme değeri dosyadaki değeri ezer', () {
    expect(
      EnvConfig.pick('https://a.supabase.co', 'https://b.supabase.co'),
      'https://a.supabase.co',
    );
    expect(
      EnvConfig.pick('', '  https://b.supabase.co  '),
      'https://b.supabase.co',
    );
  });

  test('örnek anahtarlar bağlı sayılmaz', () {
    const config = EnvConfig(
      supabaseUrl: 'https://YOUR_PROJECT_REF.supabase.co',
      supabaseAnonKey: 'YOUR_SUPABASE_ANON_KEY',
      agoraAppId: '',
    );

    expect(config.isSupabaseConfigured, isFalse);
    expect(config.isAgoraConfigured, isFalse);
  });

  test('yerel Supabase adresi ve Agora kimliği kabul edilir', () {
    const config = EnvConfig(
      supabaseUrl: 'http://127.0.0.1:54321',
      supabaseAnonKey: 'local-anon-key',
      agoraAppId: 'agora-app',
    );

    expect(config.isSupabaseConfigured, isTrue);
    expect(config.isAgoraConfigured, isTrue);
  });
}
