import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/agora/agora_config.dart';
import 'package:hadikonus/core/config/env_provider.dart';
import 'package:hadikonus/core/routing/routes.dart';
import 'package:hadikonus/core/supabase/supabase_providers.dart';
import 'package:hadikonus/core/widgets/brand_mark.dart';
import 'package:hadikonus/core/widgets/status_card.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final env = ref.watch(envConfigProvider);
    final ready = ref.watch(supabaseReadyProvider);
    final agora = ref.watch(agoraConfigProvider);
    final scheme = Theme.of(context).colorScheme;

    final serverMessage = switch ((env.isSupabaseConfigured, ready)) {
      (false, _) => l10n.serverMissing,
      (true, false) => l10n.serverFailed,
      (true, true) => l10n.serverReady,
    };

    return Scaffold(
      appBar: AppBar(title: Text(l10n.homeTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const BrandMark(size: 72),
                  const SizedBox(height: 16),
                  Text(
                    l10n.homeWelcome,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.homeBody,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 16),
                  Container(
                    height: 3,
                    width: 72,
                    decoration: BoxDecoration(
                      color: scheme.secondary,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('open-settings'),
            onPressed: () => context.push(AppRoutes.settings),
            icon: const Icon(Icons.palette_outlined),
            label: Text(l10n.openSettings),
          ),
          const SizedBox(height: 16),
          StatusCard(
            title: 'Supabase',
            message: serverMessage,
            icon: Icons.cloud_outlined,
          ),
          const SizedBox(height: 12),
          StatusCard(
            title: 'Agora',
            message: agora.isConfigured ? l10n.voiceReady : l10n.voiceWaiting,
            icon: Icons.graphic_eq_rounded,
          ),
        ],
      ),
    );
  }
}
