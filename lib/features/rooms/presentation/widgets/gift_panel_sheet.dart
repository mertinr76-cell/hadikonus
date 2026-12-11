import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/features/rooms/data/room_models.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

/// Ses odası hediye paneli — Falla’ya yakın grid + alıcı şeridi (orijinal UI).
class GiftPanelSheet extends StatefulWidget {
  const GiftPanelSheet({
    super.key,
    required this.gifts,
    required this.receivers,
    required this.initialReceiver,
  });

  final List<GiftCatalogItem> gifts;
  final List<RoomMember> receivers;
  final RoomMember initialReceiver;

  static Future<({GiftCatalogItem gift, RoomMember receiver})?> show({
    required BuildContext context,
    required List<GiftCatalogItem> gifts,
    required List<RoomMember> receivers,
    required RoomMember initialReceiver,
  }) {
    return showModalBottomSheet<({GiftCatalogItem gift, RoomMember receiver})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF16101A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) => GiftPanelSheet(
        gifts: gifts,
        receivers: receivers,
        initialReceiver: initialReceiver,
      ),
    );
  }

  @override
  State<GiftPanelSheet> createState() => _GiftPanelSheetState();
}

class _GiftPanelSheetState extends State<GiftPanelSheet> {
  late GiftCatalogItem _gift = widget.gifts.first;
  late RoomMember _receiver = widget.initialReceiver;
  var _qty = 1;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(14, 10, 14, 14 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 56,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: widget.receivers.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final member = widget.receivers[index];
                final selected = member.userId == _receiver.userId;
                return GestureDetector(
                  onTap: () => setState(() => _receiver = member),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: selected ? AppColors.teal : Colors.white24,
                        width: selected ? 2 : 1,
                      ),
                      color: selected
                          ? AppColors.teal.withValues(alpha: 0.15)
                          : Colors.white10,
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: AppColors.nightChip,
                          child: Text(
                            (member.displayName ?? '?')
                                .substring(0, 1)
                                .toUpperCase(),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          member.displayName ?? 'Üye',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 260,
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.78,
              ),
              itemCount: widget.gifts.length,
              itemBuilder: (context, index) {
                final gift = widget.gifts[index];
                final selected = gift.id == _gift.id;
                return GestureDetector(
                  onTap: () => setState(() => _gift = gift),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: const Color(0xFF22182A),
                      border: Border.all(
                        color: selected ? AppColors.coral : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: Column(
                      children: [
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: SweepGradient(
                                colors: gift.isFullscreen
                                    ? const [
                                        AppColors.nightGold,
                                        AppColors.coral,
                                        AppColors.teal,
                                        AppColors.nightGold,
                                      ]
                                    : const [
                                        Color(0xFF5C6BC0),
                                        AppColors.teal,
                                        Color(0xFF5C6BC0),
                                      ],
                              ),
                            ),
                            child: Icon(
                              gift.isFullscreen
                                  ? Icons.auto_awesome
                                  : Icons.card_giftcard,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          gift.nameTr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.monetization_on,
                              size: 12,
                              color: AppColors.nightGold,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              '${gift.coinPrice}',
                              style: const TextStyle(
                                color: AppColors.nightGold,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final q in const [1, 7, 17, 77])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text('x$q'),
                    selected: _qty == q,
                    onSelected: (_) => setState(() => _qty = q),
                    selectedColor: AppColors.coral,
                    labelStyle: TextStyle(
                      color: _qty == q ? Colors.white : Colors.white70,
                      fontWeight: FontWeight.w700,
                    ),
                    backgroundColor: Colors.white10,
                  ),
                ),
              const Spacer(),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.coral,
                  minimumSize: const Size(120, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                ),
                onPressed: () => Navigator.pop(
                  context,
                  (gift: _gift, receiver: _receiver),
                ),
                child: Text(l10n.sendGiftAction),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
