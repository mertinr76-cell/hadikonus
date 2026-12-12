import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';

/// Falla tarzı "Oda türü" seçici — önizleme + Kullan.
class MicLayoutSheet extends StatefulWidget {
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
      isScrollControlled: true,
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
  State<MicLayoutSheet> createState() => _MicLayoutSheetState();
}

class _MicLayoutSheetState extends State<MicLayoutSheet> {
  late String _selected;

  static const _options = <({String id, String title, String subtitle, int? price})>[
    (id: 'five', title: '5 mik', subtitle: 'Tek sıra', price: null),
    (id: 'ten', title: '10 mik', subtitle: '2 × 5', price: null),
    (id: 'fifteen', title: '15 mik', subtitle: '3 × 5', price: null),
    (id: 'twenty', title: '20 mik', subtitle: '2 × 10', price: null),
    (id: 'throne', title: '2 taht + 10', subtitle: 'Tahtlı', price: 7000),
  ];

  @override
  void initState() {
    super.initState();
    _selected = widget.current;
  }

  String _previewLabel(String id) {
    return switch (id) {
      'five' => '5',
      'ten' => '10',
      'fifteen' => '15',
      'twenty' => '20',
      'throne' => 'Taht',
      _ => id,
    };
  }

  @override
  Widget build(BuildContext context) {
    final thronePrice = widget.throneUnlocked ? null : 7000;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Oda türü',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              height: 160,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: const Color(0xFF162428),
                border: Border.all(color: AppColors.teal.withValues(alpha: 0.5)),
              ),
              alignment: Alignment.center,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _previewLabel(_selected),
                    style: const TextStyle(
                      color: AppColors.nightGold,
                      fontSize: 42,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _options.firstWhere((o) => o.id == _selected).subtitle,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 108,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _options.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final opt = _options[index];
                  final selected = opt.id == _selected;
                  final price = opt.id == 'throne' ? thronePrice : null;
                  return GestureDetector(
                    onTap: () => setState(() => _selected = opt.id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 96,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: const Color(0xFF162428),
                        border: Border.all(
                          color: selected ? AppColors.teal : Colors.white12,
                          width: selected ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            opt.title,
                            style: TextStyle(
                              color: selected ? AppColors.teal : Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            opt.subtitle,
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 11,
                            ),
                          ),
                          if (price != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              '$price',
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
            const SizedBox(height: 16),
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
