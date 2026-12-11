import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:hadikonus/app.dart';
import 'package:hadikonus/core/config/env_config.dart';
import 'package:hadikonus/core/config/env_provider.dart';
import 'package:hadikonus/core/supabase/supabase_providers.dart';
import 'package:hadikonus/core/theme/theme_mode_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final env = await EnvConfig.load();
  var supabaseReady = false;
  if (env.isSupabaseConfigured) {
    try {
      await Supabase.initialize(
        url: env.supabaseUrl,
        publishableKey: env.supabaseAnonKey,
      );
      supabaseReady = true;
    } on Object {
      supabaseReady = false;
    }
  }

  final preferences = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [
        envConfigProvider.overrideWithValue(env),
        supabaseReadyProvider.overrideWithValue(supabaseReady),
        sharedPreferencesProvider.overrideWithValue(preferences),
      ],
      child: const HadiKonusApp(),
    ),
  );
}
