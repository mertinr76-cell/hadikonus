import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/theme_mode_controller.dart';

final localeControllerProvider =
    NotifierProvider<LocaleController, Locale?>(LocaleController.new);

class LocaleController extends Notifier<Locale?> {
  static const storageKey = 'hadikonus.locale';

  @override
  Locale? build() {
    final raw = ref.watch(sharedPreferencesProvider).getString(storageKey);
    return switch (raw) {
      'en' => const Locale('en'),
      'tr' => const Locale('tr'),
      _ => null, // sistem dili
    };
  }

  Future<void> setLocale(Locale? locale) async {
    state = locale;
    final prefs = ref.read(sharedPreferencesProvider);
    if (locale == null) {
      await prefs.remove(storageKey);
    } else {
      await prefs.setString(storageKey, locale.languageCode);
    }
  }
}
