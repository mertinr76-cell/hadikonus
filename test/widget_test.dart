import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hadikonus/app.dart';
import 'package:hadikonus/core/routing/app_router.dart';
import 'package:hadikonus/core/theme/theme_mode_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<SharedPreferences> openApp(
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
    return preferences;
  }

  testWidgets('açılıştan ana sayfaya geçer ve gece görünümünü hatırlar', (
    tester,
  ) async {
    final preferences = await openApp(tester, locale: const Locale('tr'));

    expect(find.text('HadiKonuş'), findsOneWidget);
    await tester.pumpAndSettle();

    expect(find.text('Hoş geldin'), findsOneWidget);
    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Gece'));
    await tester.pumpAndSettle();

    final context = tester.element(find.text('Görünüm'));
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(preferences.getString(ThemeModeController.storageKey), 'dark');
  });

  testWidgets('desteklenmeyen telefon dili Türkçeye düşer', (tester) async {
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await openApp(tester, deviceLocale: const Locale('fr'));
    await tester.pumpAndSettle();

    expect(find.text('Hoş geldin'), findsOneWidget);
  });

  testWidgets('İngilizce telefon İngilizce görür', (tester) async {
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await openApp(tester, deviceLocale: const Locale('en'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome'), findsOneWidget);
  });
}
