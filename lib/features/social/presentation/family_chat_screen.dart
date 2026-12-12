import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/core/theme/app_surfaces.dart';
import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
import 'package:hadikonus/features/social/data/social_repository.dart';
import 'package:hadikonus/features/social/presentation/family_emblem.dart';

class FamilyChatScreen extends ConsumerStatefulWidget {
  const FamilyChatScreen({super.key, required this.familyId, this.familyName});

  final String familyId;
  final String? familyName;

  @override
  ConsumerState<FamilyChatScreen> createState() => _FamilyChatScreenState();
}

class _FamilyChatScreenState extends ConsumerState<FamilyChatScreen> {
  final _controller = TextEditingController();
  var _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) {
      return;
    }
    setState(() => _sending = true);
    try {
      await ref.read(socialRepositoryProvider)?.sendFamilyMessage(
            familyId: widget.familyId,
            body: text,
          );
      _controller.clear();
      ref.invalidate(familyMessagesProvider(widget.familyId));
      ref.invalidate(myFamilyProvider);
    } on Object catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(friendlySocialError(error))),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppSurfaces.of(context);
    final me = ref.watch(authUserProvider)?.id;
    final family = ref.watch(myFamilyProvider).value;
    final messages = ref.watch(familyMessagesProvider(widget.familyId));

    return Scaffold(
      backgroundColor: s.page,
      appBar: AppBar(
        backgroundColor: s.card,
        foregroundColor: s.ink,
        title: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.gold.withValues(alpha: 0.2),
              child: Icon(
                familyEmblemIcon(family?.emblemKey ?? 'crown'),
                color: AppColors.goldDeep,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.familyName ?? family?.name ?? 'Klan sohbeti',
                style: TextStyle(fontWeight: FontWeight.w900, color: s.ink),
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: messages.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text(friendlySocialError(e))),
              data: (items) {
                if (items.isEmpty) {
                  return Center(
                    child: Text(
                      'Klan sohbeti boş — ilk mesajı yaz.',
                      style: TextStyle(color: s.muted),
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final m = items[index];
                    final mine = m.senderId == me;
                    return Align(
                      alignment:
                          mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
                        ),
                        decoration: BoxDecoration(
                          color: mine
                              ? AppColors.teal.withValues(alpha: 0.22)
                              : s.card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: s.divider),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!mine)
                              Text(
                                m.senderName ?? 'Üye',
                                style: TextStyle(
                                  color: AppColors.tealDeep,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                ),
                              ),
                            Text(
                              m.body,
                              style: TextStyle(color: s.ink, fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => unawaited(_send()),
                      decoration: InputDecoration(
                        hintText: 'Klan mesajı yaz...',
                        filled: true,
                        fillColor: s.card,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(99),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : () => unawaited(_send()),
                    icon: _sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
