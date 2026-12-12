import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/features/mall/data/mall_repository.dart';
import 'package:hadikonus/features/mall/data/svip_repository.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key, this.initialTab});

  /// `gold` | `diamond`
  final String? initialTab;

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _amount = TextEditingController(text: '100');
  bool _showBozdur = false;

  static const _goldPacks = <(int coins, String price)>[
    (420, '₺29'),
    (900, '₺59'),
    (2100, '₺129'),
    (4500, '₺249'),
    (9800, '₺499'),
    (21000, '₺999'),
  ];

  @override
  void initState() {
    super.initState();
    final start = widget.initialTab == 'diamond' ? 1 : 0;
    _tabs = TabController(length: 2, vsync: this, initialIndex: start);
    _tabs.addListener(() {
      if (!_tabs.indexIsChanging) {
        setState(() => _showBozdur = false);
      }
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _buyGoldPack(int packCoins) async {
    final repo = ref.read(mallRepositoryProvider);
    final svipRepo = ref.read(svipRepositoryProvider);
    try {
      if (repo != null) {
        try {
          final result = await repo.simulateGoldRecharge(packCoins);
          await svipRepo.syncLocal(result.svipPoints);
          refreshEconomy(ref);
          if (!mounted) {
            return;
          }
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '+$packCoins altın · SVIP puan ${result.svipPoints}'
                '${result.svipLevel > 0 ? ' · SVIP${result.svipLevel}' : ''}',
              ),
            ),
          );
          return;
        } on Object {
          // RPC yoksa yalnızca yerel SVIP puanı.
        }
      }
      final status = await svipRepo.recordRecharge(packCoins);
      refreshSvip(ref);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Test çekim: +$packCoins SVIP puan · seviye ${status.level}',
          ),
        ),
      );
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlyRpcError(error))),
        );
      }
    }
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
    if (diamonds < 100 || diamonds % 10 != 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Bozdurulacak elmas 100+ ve 10’un katı olmalı.',
          ),
        ),
      );
      return;
    }
    try {
      final coins = await repo.convertDiamonds(diamonds);
      refreshEconomy(ref);
      if (mounted) {
        setState(() => _showBozdur = false);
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
    final coins = wallet.value?.coins ?? 0;
    final diamonds = wallet.value?.diamonds ?? 0;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageBg = isDark ? const Color(0xFF0E1116) : const Color(0xFFF7F8FB);
    final ink = isDark ? Colors.white : AppColors.ink;
    final muted = isDark ? Colors.white54 : Colors.black45;

    return Scaffold(
      backgroundColor: pageBg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () {
                      if (_showBozdur) {
                        setState(() => _showBozdur = false);
                      } else {
                        context.pop();
                      }
                    },
                    icon: Icon(
                      Icons.arrow_back_ios_new,
                      size: 18,
                      color: ink,
                    ),
                  ),
                  Expanded(
                    child: _showBozdur
                        ? Text(
                            'Bozdur',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 17,
                              color: ink,
                            ),
                          )
                        : TabBar(
                            controller: _tabs,
                            labelColor: ink,
                            unselectedLabelColor: muted,
                            indicatorColor: ink,
                            indicatorSize: TabBarIndicatorSize.label,
                            labelStyle: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                            ),
                            tabs: const [
                              Tab(text: 'Altın'),
                              Tab(text: 'Elmas'),
                            ],
                          ),
                  ),
                  IconButton(
                    onPressed: () {},
                    icon: Icon(Icons.receipt_long_outlined, color: ink),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _showBozdur
                  ? _BozdurPane(
                      diamonds: diamonds,
                      coins: coins,
                      controller: _amount,
                      onConvert: () => unawaited(_convert()),
                      convertLabel: l10n.convertAction,
                      dark: isDark,
                    )
                  : TabBarView(
                      controller: _tabs,
                      children: [
                        _GoldTab(
                          coins: coins,
                          packs: _goldPacks,
                          dark: isDark,
                          onRefresh: () => ref.invalidate(myWalletProvider),
                          onBuyPack: (packCoins) => unawaited(
                            _buyGoldPack(packCoins),
                          ),
                        ),
                        _DiamondTab(
                          diamonds: diamonds,
                          dark: isDark,
                          onBozdur: () => setState(() => _showBozdur = true),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoldTab extends StatelessWidget {
  const _GoldTab({
    required this.coins,
    required this.packs,
    required this.onRefresh,
    required this.onBuyPack,
    this.dark = false,
  });

  final int coins;
  final List<(int, String)> packs;
  final VoidCallback onRefresh;
  final void Function(int coins) onBuyPack;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final ink = dark ? Colors.white : AppColors.ink;
    final muted = dark ? Colors.white54 : Colors.black54;
    final card = dark ? const Color(0xFF171B22) : Colors.white;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        Row(
          children: [
            Text(
              'Altınım:',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: muted,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 28,
              height: 28,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [Color(0xFFFFF59D), Color(0xFFFFB300)],
                ),
              ),
              child: const Icon(
                Icons.monetization_on,
                color: Color(0xFF8A5A00),
                size: 18,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              _fmt(coins),
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 26,
                color: ink,
              ),
            ),
            IconButton(
              onPressed: onRefresh,
              icon: Icon(Icons.refresh, size: 18, color: ink),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          height: 96,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              colors: [Color(0xFFFF7043), Color(0xFFFF1744)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFF1744).withValues(alpha: 0.28),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Hoş geldin paketi',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'İlk yüklemede ekstra jeton',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF176),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: const Text(
                  'Yakında',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFBF360C),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: packs.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.2,
          ),
          itemBuilder: (context, index) {
            final pack = packs[index];
            return Material(
              color: card,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                onTap: () => onBuyPack(pack.$1),
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.monetization_on,
                        color: Color(0xFFFFB300),
                        size: 36,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _fmt(pack.$1),
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                          color: ink,
                        ),
                      ),
                      Text(
                        pack.$2,
                        style: TextStyle(
                          color: muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'SVIP puanı',
                        style: TextStyle(
                          color: dark
                              ? const Color(0xFFFF8A65)
                              : const Color(0xFFE64A19),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _DiamondTab extends StatelessWidget {
  const _DiamondTab({
    required this.diamonds,
    required this.onBozdur,
    this.dark = false,
  });

  final int diamonds;
  final VoidCallback onBozdur;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Container(
          height: 120,
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Color(0xFF1565C0), Color(0xFF42A5F5)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1565C0).withValues(alpha: 0.3),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Elmasım',
                      style: TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _fmt(diamonds),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 30,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.diamond, color: Colors.white, size: 56),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Hediye al, elmas kazan',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: dark ? Colors.white54 : Colors.black45,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: OutlinedButton(
            onPressed: onBozdur,
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF00ACC1),
              side: const BorderSide(color: Color(0xFF00ACC1), width: 1.4),
              padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            child: const Text(
              'Bozdur',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
            ),
          ),
        ),
      ],
    );
  }
}

class _BozdurPane extends StatelessWidget {
  const _BozdurPane({
    required this.diamonds,
    required this.coins,
    required this.controller,
    required this.onConvert,
    required this.convertLabel,
    this.dark = false,
  });

  final int diamonds;
  final int coins;
  final TextEditingController controller;
  final VoidCallback onConvert;
  final String convertLabel;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final ink = dark ? Colors.white : AppColors.ink;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        _BalanceLine(
          label: 'Elmas bakiyesi',
          value: _fmt(diamonds),
          icon: Icons.diamond,
          iconColor: const Color(0xFF42A5F5),
          dark: dark,
        ),
        Divider(height: 28, color: dark ? Colors.white12 : null),
        _BalanceLine(
          label: 'Altın bakiyesi',
          value: _fmt(coins),
          icon: Icons.monetization_on,
          iconColor: const Color(0xFFFFB300),
          dark: dark,
        ),
        const SizedBox(height: 22),
        Text(
          'Miktarı girin (100 ve üstü olmalı)',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15,
            color: ink,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('convert-amount'),
          controller: controller,
          keyboardType: TextInputType.number,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: ink,
          ),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.diamond, color: Color(0xFF42A5F5)),
            filled: true,
            fillColor: dark ? const Color(0xFF171B22) : Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 22),
        Material(
          color: Colors.transparent,
          child: InkWell(
            key: const Key('convert-submit'),
            onTap: onConvert,
            borderRadius: BorderRadius.circular(99),
            child: Ink(
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(99),
                gradient: const LinearGradient(
                  colors: [Color(0xFF26C6DA), Color(0xFF00ACC1)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF00ACC1).withValues(alpha: 0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  convertLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Bozdurulacak elmas miktarı 10 ve katları olmalıdır',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: dark ? Colors.white38 : Colors.black38,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class _BalanceLine extends StatelessWidget {
  const _BalanceLine({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
    this.dark = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: TextStyle(
            color: dark ? Colors.white54 : Colors.black54,
            fontSize: 14,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 16,
            color: dark ? Colors.white : null,
          ),
        ),
        const SizedBox(width: 6),
        Icon(icon, color: iconColor, size: 22),
      ],
    );
  }
}

String _fmt(num n) {
  final s = n.round().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final fromEnd = s.length - i;
    buf.write(s[i]);
    if (fromEnd > 1 && fromEnd % 3 == 1) {
      buf.write(',');
    }
  }
  return buf.toString();
}
