import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/features/rooms/data/room_models.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

/// Falla tarzı hediye paneli: sekmeler + grid + miktar + Gönder.
class GiftPanelSheet extends StatefulWidget {
  const GiftPanelSheet({
    super.key,
    required this.gifts,
    required this.receivers,
    this.initialReceiver,
    this.coinBalance = 0,
  });

  final List<GiftCatalogItem> gifts;
  final List<RoomMember> receivers;
  final RoomMember? initialReceiver;
  final int coinBalance;

  static Future<({GiftCatalogItem gift, RoomMember receiver, int qty})?> show({
    required BuildContext context,
    required List<GiftCatalogItem> gifts,
    required List<RoomMember> receivers,
    RoomMember? initialReceiver,
    int coinBalance = 0,
  }) {
    return showModalBottomSheet<
        ({GiftCatalogItem gift, RoomMember receiver, int qty})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0E1A1C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) => GiftPanelSheet(
        gifts: gifts,
        receivers: receivers,
        initialReceiver: initialReceiver ??
            (receivers.isNotEmpty ? receivers.first : null),
        coinBalance: coinBalance,
      ),
    );
  }

  @override
  State<GiftPanelSheet> createState() => _GiftPanelSheetState();
}

class _GiftPanelSheetState extends State<GiftPanelSheet>
    with SingleTickerProviderStateMixin {
  static const _tabs = [
    ('gift', 'Hediye'),
    ('relationship', 'Yakın İlişki'),
    ('event', 'Etkinlik'),
    ('country', 'Ülke'),
    ('bag', 'Çanta'),
  ];

  late TabController _tabsCtrl;
  late GiftCatalogItem? _gift;
  RoomMember? _receiver;
  var _qty = 1;

  @override
  void initState() {
    super.initState();
    _tabsCtrl = TabController(length: _tabs.length, vsync: this);
    _receiver = widget.initialReceiver;
    _gift = _giftsFor('gift').isNotEmpty ? _giftsFor('gift').first : null;
    _tabsCtrl.addListener(() {
      if (_tabsCtrl.indexIsChanging) {
        return;
      }
      final cat = _tabs[_tabsCtrl.index].$1;
      final list = _giftsFor(cat);
      setState(() => _gift = list.isEmpty ? null : list.first);
    });
  }

  @override
  void dispose() {
    _tabsCtrl.dispose();
    super.dispose();
  }

  List<GiftCatalogItem> _giftsFor(String category) {
    if (category == 'bag') {
      return const [];
    }
    return widget.gifts.where((g) => g.category == category).toList();
  }

  IconData _iconFor(GiftCatalogItem gift) {
    if (gift.isFullscreen) {
      return Icons.auto_awesome;
    }
    switch (gift.category) {
      case 'relationship':
        return Icons.favorite;
      case 'event':
        return Icons.celebration;
      case 'country':
        return Icons.public;
      default:
        return Icons.card_giftcard;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final cat = _tabs[_tabsCtrl.index].$1;
    final list = _giftsFor(cat);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(12, 8, 12, 10 + bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                if (widget.receivers.isEmpty)
                  const Text(
                    'Alıcı yok — katalogu incele',
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  )
                else
                  SizedBox(
                    height: 40,
                    width: 160,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: widget.receivers.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 6),
                      itemBuilder: (context, index) {
                        final member = widget.receivers[index];
                        final selected = member.userId == _receiver?.userId;
                        return GestureDetector(
                          onTap: () => setState(() => _receiver = member),
                          child: CircleAvatar(
                            radius: 16,
                            backgroundColor: selected
                                ? AppColors.teal
                                : Colors.white24,
                            child: Text(
                              (member.displayName ?? '?')
                                  .substring(0, 1)
                                  .toUpperCase(),
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                if (widget.receivers.isNotEmpty)
                  Text(
                    '${widget.receivers.length} kullanıcı',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                const Spacer(),
                const CircleAvatar(
                  radius: 18,
                  backgroundColor: Color(0xFF00C853),
                  child: Icon(Icons.mic, color: Colors.white, size: 18),
                ),
                const SizedBox(width: 8),
                const CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.white24,
                  child: Icon(Icons.home, color: Colors.white, size: 18),
                ),
              ],
            ),
            TabBar(
              controller: _tabsCtrl,
              isScrollable: true,
              indicatorColor: AppColors.teal,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white54,
              tabs: [for (final t in _tabs) Tab(text: t.$2)],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 280,
              child: cat == 'bag'
                  ? const Center(
                      child: Text(
                        'Pakette hiçbir şey yok',
                        style: TextStyle(color: Colors.white54),
                      ),
                    )
                  : GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 8,
                        childAspectRatio: 0.72,
                      ),
                      itemCount: list.length,
                      itemBuilder: (context, index) {
                        final gift = list[index];
                        final selected = gift.id == _gift?.id;
                        return GestureDetector(
                          onTap: () => setState(() => _gift = gift),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 120),
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              color: const Color(0xFF162428),
                              border: Border.all(
                                color: selected
                                    ? AppColors.teal
                                    : Colors.transparent,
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
                                                Color(0xFF455A64),
                                                AppColors.teal,
                                                Color(0xFF455A64),
                                              ],
                                      ),
                                    ),
                                    child: Icon(
                                      _iconFor(gift),
                                      color: Colors.white,
                                      size: 22,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  gift.nameTr,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${gift.coinPrice}',
                                  style: const TextStyle(
                                    color: AppColors.nightGold,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.monetization_on, color: AppColors.gold, size: 18),
                const SizedBox(width: 4),
                Text(
                  '${widget.coinBalance}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 10),
                for (final q in const [1, 7, 77, 177, 777])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: GestureDetector(
                      onTap: () => setState(() => _qty = q),
                      child: CircleAvatar(
                        radius: 14,
                        backgroundColor:
                            _qty == q ? Colors.white : Colors.white12,
                        child: Text(
                          '$q',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: _qty == q ? Colors.black : Colors.white70,
                          ),
                        ),
                      ),
                    ),
                  ),
                const Spacer(),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF00C853),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22),
                    ),
                    minimumSize: const Size(96, 40),
                  ),
                  onPressed: _gift == null || _receiver == null
                      ? null
                      : () => Navigator.pop(
                            context,
                            (
                              gift: _gift!,
                              receiver: _receiver!,
                              qty: _qty,
                            ),
                          ),
                  child: Text(l10n.sendGiftAction),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
