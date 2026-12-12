import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hadikonus/app.dart';
import 'package:hadikonus/core/routing/app_router.dart';
import 'package:hadikonus/core/theme/theme_mode_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> openApp(
    WidgetTester tester, {
    Locale? locale,
    Locale? deviceLocale,
  }) async {
    if (deviceLocale != null) {
      tester.platformDispatcher.localesTestValue = [deviceLocale];
    }
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          splashDelayProvider.overrideWithValue(Duration.zero),
          if (locale != null)
            appLocaleOverrideProvider.overrideWithValue(locale),
        ],
        child: const HadiKonusApp(),
      ),
    );
  }

  testWidgets('açılıştan giriş ekranına geçer', (tester) async {
    await openApp(tester, locale: const Locale('tr'));
    expect(find.text('HadiKonuş'), findsWidgets);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Giriş yap'), findsOneWidget);
  });

  testWidgets('kayıt ekranı açılır', (tester) async {
    await openApp(tester, locale: const Locale('tr'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Hesabın yok mu? Kayıt ol'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('Hesap oluştur'), findsOneWidget);
  });

  testWidgets('ayarlar oturumsuz erişilmez, girişe düşer', (tester) async {
    SharedPreferences.setMockInitialValues({
      ThemeModeController.storageKey: 'dark',
    });
    final preferences = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(preferences),
          splashDelayProvider.overrideWithValue(Duration.zero),
          appLocaleOverrideProvider.overrideWithValue(const Locale('tr')),
        ],
        child: const HadiKonusApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Giriş yap'), findsOneWidget);
  });

  testWidgets('desteklenmeyen telefon dili Türkçeye düşer', (tester) async {
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await openApp(tester, deviceLocale: const Locale('fr'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Giriş yap'), findsOneWidget);
  });

  testWidgets('İngilizce telefon İngilizce görür', (tester) async {
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await openApp(tester, deviceLocale: const Locale('en'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Sign in'), findsOneWidget);
  });
}
