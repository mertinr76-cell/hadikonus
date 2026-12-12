import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_surfaces.dart';
import 'package:hadikonus/core/widgets/branded_empty.dart';
import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
import 'package:hadikonus/features/social/data/social_repository.dart';

/// Basit bildirim merkezi: takipçiler + son etkileşim özeti.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppSurfaces.of(context);
    final user = ref.watch(authUserProvider);
    final counts = ref.watch(mySocialCountsProvider);
    final followers = user == null
        ? const AsyncValue<List<dynamic>>.data([])
        : ref.watch(_followersProvider);

    return Scaffold(
      backgroundColor: s.page,
      appBar: AppBar(
        title: const Text('Bildirimler'),
        backgroundColor: s.card,
        foregroundColor: s.ink,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          counts.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('$e', style: TextStyle(color: s.muted)),
            data: (c) => Row(
              children: [
                _Stat(label: 'Takipçi', value: '${c.followers}'),
                _Stat(label: 'Takip', value: '${c.following}'),
                _Stat(label: 'Ziyaret', value: '${c.visitors}'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Son takipçiler',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: s.ink,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 8),
          followers.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text('$e', style: TextStyle(color: s.muted)),
            data: (list) {
              if (list.isEmpty) {
                return const BrandedEmpty(
                  icon: Icons.notifications_none,
                  title: 'Henüz bildirim yok',
                  subtitle:
                      'Seni takip edenler ve ziyaretler burada görünecek.',
                );
              }
              return Column(
                children: [
                  for (final p in list)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundImage: p.avatarUrl != null &&
                                p.avatarUrl!.isNotEmpty
                            ? NetworkImage(p.avatarUrl!)
                            : null,
                        child: p.avatarUrl == null || p.avatarUrl!.isEmpty
                            ? Text(
                                p.displayName.isEmpty
                                    ? '?'
                                    : p.displayName.substring(0, 1),
                              )
                            : null,
                      ),
                      title: Text(
                        p.displayName,
                        style: TextStyle(
                          color: s.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        'Seni takip etmeye başladı',
                        style: TextStyle(color: s.muted, fontSize: 12),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

final _followersProvider = FutureProvider((ref) async {
  final user = ref.watch(authUserProvider);
  final repo = ref.watch(socialRepositoryProvider);
  if (user == null || repo == null) {
    return const [];
  }
  return repo.listFollowers(user.id);
});

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final s = AppSurfaces.of(context);
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: s.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: s.divider),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                color: s.ink,
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
            Text(label, style: TextStyle(color: s.muted, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
