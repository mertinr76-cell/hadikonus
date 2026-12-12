import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/features/rooms/falla_imported_assets.dart';

/// Falla tarzı "Oda türü" seçici — klasik + kral / VIP / özel mik.
class MicLayoutSheet extends StatefulWidget {
  const MicLayoutSheet({
    super.key,
    required this.current,
    required this.throneUnlocked,
    required this.vipUnlocked,
    required this.specialUnlocked,
    required this.coinBalance,
  });

  final String current;
  final bool throneUnlocked;
  final bool vipUnlocked;
  final bool specialUnlocked;
  final int coinBalance;

  static Future<String?> show({
    required BuildContext context,
    required String current,
    required bool throneUnlocked,
    required bool vipUnlocked,
    required bool specialUnlocked,
    required int coinBalance,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF0E1A1C),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) => MicLayoutSheet(
        current: current,
        throneUnlocked: throneUnlocked,
        vipUnlocked: vipUnlocked,
        specialUnlocked: specialUnlocked,
        coinBalance: coinBalance,
      ),
    );
  }

  @override
  State<MicLayoutSheet> createState() => _MicLayoutSheetState();
}

class _MicLayoutSheetState extends State<MicLayoutSheet> {
  late String _selected;

  static const _options =
      <
        ({
          String id,
          String title,
          String subtitle,
          int? price,
          IconData icon,
          Color accent,
        })
      >[
        (
          id: 'five',
          title: '5 mik',
          subtitle: 'Tek sıra',
          price: null,
          icon: Icons.mic,
          accent: Color(0xFF80CBC4),
        ),
        (
          id: 'ten',
          title: '10 mik',
          subtitle: '2 × 5',
          price: null,
          icon: Icons.grid_view_rounded,
          accent: Color(0xFF90CAF9),
        ),
        (
          id: 'fifteen',
          title: '15 mik',
          subtitle: '3 × 5',
          price: null,
          icon: Icons.apps,
          accent: Color(0xFFA5D6A7),
        ),
        (
          id: 'twenty',
          title: '20 mik',
          subtitle: '2 × 10',
          price: null,
          icon: Icons.view_comfy_alt,
          accent: Color(0xFFFFCC80),
        ),
        (
          id: 'throne',
          title: 'Kral koltuk',
          subtitle: '2 taht + 10',
          price: 7000,
          icon: Icons.chair_alt_rounded,
          accent: Color(0xFFFFD54F),
        ),
        (
          id: 'vip',
          title: 'VIP mik',
          subtitle: '2 VIP + 6',
          price: 3000,
          icon: Icons.workspace_premium,
          accent: Color(0xFFE040FB),
        ),
        (
          id: 'special',
          title: 'Özel mik',
          subtitle: 'Efektli 10',
          price: 2000,
          icon: Icons.auto_awesome,
          accent: Color(0xFF00E5FF),
        ),
      ];

  @override
  void initState() {
    super.initState();
    _selected = widget.current;
  }

  int? _priceFor(String id) {
    return switch (id) {
      'throne' => widget.throneUnlocked ? null : 7000,
      'vip' => widget.vipUnlocked ? null : 3000,
      'special' => widget.specialUnlocked ? null : 2000,
      _ => null,
    };
  }

  Widget _previewDots(String id) {
    final accent = _options.firstWhere((o) => o.id == id).accent;
    List<List<int>> rows;
    switch (id) {
      case 'five':
        rows = [
          [0, 0, 0, 0, 0],
        ];
      case 'fifteen':
        rows = [
          [0, 0, 0, 0, 0],
          [0, 0, 0, 0, 0],
          [0, 0, 0, 0, 0],
        ];
      case 'twenty':
        rows = [
          [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
          [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
        ];
      case 'throne':
        rows = [
          [1, 1],
          [0, 0, 0, 0, 0],
          [0, 0, 0, 0, 0],
        ];
      case 'vip':
        rows = [
          [2, 2],
          [0, 0, 0],
          [0, 0, 0],
        ];
      case 'special':
        rows = [
          [3, 3, 3, 3, 3],
          [3, 3, 3, 3, 3],
        ];
      case 'ten':
      default:
        rows = [
          [0, 0, 0, 0, 0],
          [0, 0, 0, 0, 0],
        ];
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final row in rows) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final kind in row)
                Container(
                  width: kind == 0 ? 10 : 14,
                  height: kind == 0 ? 10 : 14,
                  margin: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: kind == 0
                        ? null
                        : LinearGradient(
                            colors: [
                              accent,
                              accent.withValues(alpha: 0.55),
                            ],
                          ),
                    color: kind == 0 ? Colors.white24 : null,
                    border: Border.all(
                      color: kind == 0
                          ? Colors.white38
                          : accent.withValues(alpha: 0.9),
                    ),
                    boxShadow: kind == 0
                        ? null
                        : [
                            BoxShadow(
                              color: accent.withValues(alpha: 0.45),
                              blurRadius: 6,
                            ),
                          ],
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final selected = _options.firstWhere((o) => o.id == _selected);
    final price = _priceFor(_selected);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Oda türü · mik özelleştir',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              height: 168,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    const Color(0xFF162428),
                    selected.accent.withValues(alpha: 0.18),
                  ],
                ),
                border: Border.all(
                  color: selected.accent.withValues(alpha: 0.55),
                ),
              ),
              child: Stack(
                children: [
                  Center(child: _previewDots(_selected)),
                  Positioned(
                    left: 14,
                    bottom: 12,
                    child: Row(
                      children: [
                        Icon(selected.icon, color: selected.accent, size: 18),
                        const SizedBox(width: 6),
                        Text(
                          selected.title,
                          style: TextStyle(
                            color: selected.accent,
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (price != null)
                    Positioned(
                      right: 14,
                      bottom: 12,
                      child: Text(
                        '$price jeton',
                        style: const TextStyle(
                          color: AppColors.nightGold,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  if (_selected == 'special')
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Image.asset(
                        FallaAssets.seatFxAt(3),
                        width: 36,
                        height: 36,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 118,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _options.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final opt = _options[index];
                  final isSelected = opt.id == _selected;
                  final optPrice = _priceFor(opt.id);
                  return GestureDetector(
                    onTap: () => setState(() => _selected = opt.id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 104,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: const Color(0xFF162428),
                        border: Border.all(
                          color: isSelected ? opt.accent : Colors.white12,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            opt.icon,
                            color: isSelected ? opt.accent : Colors.white70,
                            size: 22,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            opt.title,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: isSelected ? opt.accent : Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            opt.subtitle,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 10,
                            ),
                          ),
                          if (optPrice != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              '$optPrice',
                              style: const TextStyle(
                                color: AppColors.nightGold,
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Bakiye: ${widget.coinBalance} jeton',
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF00C853),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                onPressed: () => Navigator.pop(context, _selected),
                child: const Text(
                  'Kullan',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
