import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/features/games/data/games_repository.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';
import 'package:hadikonus/features/rooms/presentation/room_controller.dart';
import 'package:hadikonus/features/rooms/presentation/widgets/pk_start_sheet.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

Future<void> showRoomGamesSheet(
  BuildContext context,
  WidgetRef ref, {
  required String roomId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => _RoomGamesSheet(roomId: roomId),
  );
}

class _RoomGamesSheet extends ConsumerStatefulWidget {
  const _RoomGamesSheet({required this.roomId});

  final String roomId;

  @override
  ConsumerState<_RoomGamesSheet> createState() => _RoomGamesSheetState();
}

class _RoomGamesSheetState extends ConsumerState<_RoomGamesSheet> {
  int _stake = 10;
  bool _busy = false;
  String? _lastResult;

  Future<void> _play(String code) async {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(gamesRepositoryProvider);
    if (repo == null) {
      return;
    }
    setState(() => _busy = true);
    try {
      final result = await repo.play(
        roomId: widget.roomId,
        gameCode: code,
        stake: _stake,
      );
      ref.invalidate(myWalletProvider);
      setState(() {
        if (code == 'dice') {
          _lastResult = l10n.diceResult(result.roll ?? 0, result.payout);
        } else {
          _lastResult = l10n.luckResult(result.score ?? 0, result.payout);
        }
      });
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$error')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.roomGamesTitle, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(l10n.roomGamesHelp),
          const SizedBox(height: 16),
          Text('${l10n.stakeLabel}: $_stake'),
          Slider(
            value: _stake.toDouble(),
            min: 1,
            max: 100,
            divisions: 99,
            label: '$_stake',
            onChanged: _busy
                ? null
                : (value) => setState(() => _stake = value.round()),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: _busy ? null : () => unawaited(_play('dice')),
                  child: Text(l10n.diceGame),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.tonal(
                  onPressed: _busy ? null : () => unawaited(_play('luck')),
                  child: Text(l10n.luckGame),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () async {
                    final session =
                        ref.read(roomSessionProvider(widget.roomId));
                    if (session.pk != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Bu odada zaten süren bir PK var.'),
                        ),
                      );
                      return;
                    }
                    Navigator.pop(context);
                    await showPkStartSheet(
                      context,
                      ref,
                      roomId: widget.roomId,
                      members: session.members,
                    );
                  },
            icon: const Icon(Icons.sports_mma),
            label: const Text('PK Maçı (20 altın)'),
          ),
          if (_lastResult != null) ...[
            const SizedBox(height: 16),
            Text(
              _lastResult!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ],
      ),
    );
  }
}
