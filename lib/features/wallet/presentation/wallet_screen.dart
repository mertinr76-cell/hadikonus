import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/features/mall/data/mall_repository.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key});

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> {
  final _amount = TextEditingController(text: '10');

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _convert() async {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(mallRepositoryProvider);
    final diamonds = int.tryParse(_amount.text.trim());
    if (repo == null || diamonds == null || diamonds <= 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.invalidAmount)));
      return;
    }
    try {
      final coins = await repo.convertDiamonds(diamonds);
      refreshEconomy(ref);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.convertSuccess(coins))),
        );
      }
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyRpcError(error))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final wallet = ref.watch(myWalletProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.walletTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${l10n.coinsLabel}: ${wallet.value?.coins ?? 0}',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${l10n.diamondsLabel}: ${wallet.value?.diamonds ?? 0}',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(l10n.convertTitle, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(l10n.convertHelp),
          const SizedBox(height: 12),
          TextField(
            key: const Key('convert-amount'),
            controller: _amount,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: l10n.diamondsLabel,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('convert-submit'),
            onPressed: () => unawaited(_convert()),
            child: Text(l10n.convertAction),
          ),
        ],
      ),
    );
  }
}
