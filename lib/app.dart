import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/locale/locale_controller.dart';
import 'package:hadikonus/core/routing/app_router.dart';
import 'package:hadikonus/core/theme/app_theme.dart';
import 'package:hadikonus/core/theme/theme_mode_controller.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/room_pip_overlay.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

class HadiKonusApp extends ConsumerWidget {
  const HadiKonusApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final router = ref.watch(appRouterProvider);
    final locale = ref.watch(appLocaleOverrideProvider);

    return MaterialApp.router(
      title: 'HadiKonuş! Sesli Sohbet',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (context, child) {
        return RoomPipOverlay(child: child ?? const SizedBox.shrink());
      },
    );
  }
}

/// Testler dili sabitlemek için override eder. Varsayılan: ayarlardaki dil.
final appLocaleOverrideProvider = Provider<Locale?>((ref) {
  return ref.watch(localeControllerProvider);
});
