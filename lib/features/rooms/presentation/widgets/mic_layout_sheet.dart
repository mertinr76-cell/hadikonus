import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';

/// Oda sahibi mik düzeni seçer. Taht modu ilk kez 7000 jeton.
class MicLayoutSheet extends StatelessWidget {
  const MicLayoutSheet({
    super.key,
    required this.current,
    required this.throneUnlocked,
    required this.coinBalance,
  });

  final String current;
  final bool throneUnlocked;
  final int coinBalance;

  static Future<String?> show({
    required BuildContext context,
    required String current,
    required bool throneUnlocked,
    required int coinBalance,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF0E1A1C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) => MicLayoutSheet(
        current: current,
        throneUnlocked: throneUnlocked,
        coinBalance: coinBalance,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final options = <({String id, String title, String subtitle, int? price})>[
      (
        id: 'five',
        title: '5 mikrofon',
        subtitle: 'Yan yana tek sıra',
        price: null,
      ),
      (
        id: 'ten',
        title: '5 + 5 mikrofon',
        subtitle: 'Üst ve alt sıra (10)',
        price: null,
      ),
      (
        id: 'twenty',
        title: '10 + 10 mikrofon',
        subtitle: 'Üst ve alt sıra (20)',
        price: null,
      ),
      (
        id: 'throne',
        title: '2 taht + 10 mik',
        subtitle: throneUnlocked
            ? 'Açıldı — istediğin zaman seç'
            : 'İlk açılış 7000 jeton',
        price: throneUnlocked ? null : 7000,
      ),
    ];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Mikrofon düzeni',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Bakiyen: $coinBalance',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.nightGold, fontSize: 12),
            ),
            const SizedBox(height: 12),
            for (final opt in options)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: current == opt.id
                          ? AppColors.teal
                          : Colors.white12,
                    ),
                  ),
                  tileColor: const Color(0xFF162428),
                  title: Text(
                    opt.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    opt.subtitle,
                    style: const TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                  trailing: opt.price == null
                      ? (current == opt.id
                            ? const Icon(Icons.check_circle, color: AppColors.teal)
                            : null)
                      : Text(
                          '${opt.price}',
                          style: const TextStyle(
                            color: AppColors.nightGold,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                  onTap: () => Navigator.pop(context, opt.id),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
