import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/routing/routes.dart';
import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
import 'package:hadikonus/features/rooms/data/rooms_repository.dart';
import 'package:hadikonus/features/rooms/room_look.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

Future<void> showCreateRoomSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => const _CreateRoomSheet(),
  );
}

class _CreateRoomSheet extends ConsumerStatefulWidget {
  const _CreateRoomSheet();

  @override
  ConsumerState<_CreateRoomSheet> createState() => _CreateRoomSheetState();
}

class _CreateRoomSheetState extends ConsumerState<_CreateRoomSheet> {
  final _title = TextEditingController();
  final _password = TextEditingController();
  final _announcement = TextEditingController();
  int _seats = 8;
  String _backgroundKey = 'night';
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _password.dispose();
    _announcement.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final repo = ref.read(roomsRepositoryProvider);
    final user = ref.read(authUserProvider);
    if (repo == null || user == null) {
      return;
    }
    final title = _title.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.requiredField)));
      return;
    }

    setState(() => _busy = true);
    try {
      final room = await repo.createRoom(
        ownerId: user.id,
        title: title,
        micSeatCount: _seats,
        announcement: _announcement.text,
        backgroundKey: _backgroundKey,
        password: _password.text.trim().isEmpty ? null : _password.text.trim(),
      );
      ref.invalidate(activeRoomsProvider);
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop();
      await context.push(AppRoutes.roomPath(room.id));
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyRoomError(error))));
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
    final bottom = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.createRoomTitle,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _title,
            decoration: InputDecoration(labelText: l10n.roomTitleLabel),
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _announcement,
            decoration: InputDecoration(labelText: l10n.roomAnnouncementLabel),
            maxLines: 2,
          ),
          const SizedBox(height: 12),
          Text(l10n.seatCountLabel),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            segments: [
              ButtonSegment(value: 8, label: Text(l10n.seatsEight)),
              ButtonSegment(value: 12, label: Text(l10n.seatsTwelve)),
            ],
            selected: {_seats},
            onSelectionChanged: (values) {
              setState(() => _seats = values.first);
            },
          ),
          const SizedBox(height: 12),
          Text(l10n.roomLookLabel),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final key in RoomLook.keys)
                ChoiceChip(
                  label: Text(_lookLabel(l10n, key)),
                  selected: _backgroundKey == key,
                  onSelected: (_) => setState(() => _backgroundKey = key),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _password,
            decoration: InputDecoration(
              labelText: l10n.roomPasswordOptional,
              helperText: l10n.roomPasswordHelp,
            ),
            obscureText: true,
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy ? null : () => unawaited(_submit()),
            child: Text(_busy ? l10n.pleaseWait : l10n.createRoomAction),
          ),
        ],
      ),
    );
  }

  String _lookLabel(AppLocalizations l10n, String key) {
    return switch (key) {
      'shore' => l10n.bgShore,
      'neon' => l10n.bgNeon,
      'rose' => l10n.bgRose,
      _ => l10n.bgNight,
    };
  }
}
