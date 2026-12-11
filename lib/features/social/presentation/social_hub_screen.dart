import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/features/social/presentation/dm_inbox_screen.dart';
import 'package:hadikonus/features/social/presentation/family_screen.dart';
import 'package:hadikonus/features/social/presentation/moments_screen.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

class SocialHubScreen extends StatelessWidget {
  const SocialHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.socialTitle),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.momentsTab),
              Tab(text: l10n.messagesTab),
              Tab(text: l10n.familyTab),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            MomentsScreen(),
            DmInboxScreen(),
            FamilyScreen(),
          ],
        ),
      ),
    );
  }
}
