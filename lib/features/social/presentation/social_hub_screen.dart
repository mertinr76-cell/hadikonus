import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/core/theme/app_surfaces.dart';
import 'package:hadikonus/features/social/presentation/family_screen.dart';
import 'package:hadikonus/features/social/presentation/moments_screen.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

/// Falla “Anlar” sekmesi — moments odaklı, aile alt sekmesi.
class SocialHubScreen extends StatelessWidget {
  const SocialHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = AppSurfaces.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: s.page,
        appBar: AppBar(
          backgroundColor: s.card,
          foregroundColor: s.ink,
          title: Text(
            l10n.momentsTab,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: s.ink,
            ),
          ),
          bottom: TabBar(
            indicatorColor: AppColors.teal,
            labelColor: s.isDark ? AppColors.teal : AppColors.tealDeep,
            unselectedLabelColor: s.muted,
            tabs: [
              Tab(text: l10n.momentsTab),
              Tab(text: l10n.familyTab),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            MomentsScreen(),
            FamilyScreen(),
          ],
        ),
      ),
    );
  }
}
