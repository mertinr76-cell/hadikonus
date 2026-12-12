import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/locale/locale_controller.dart';
import 'package:hadikonus/core/routing/routes.dart';
import 'package:hadikonus/core/theme/app_colors.dart';
import 'package:hadikonus/core/theme/theme_mode_controller.dart';
import 'package:hadikonus/features/auth/presentation/auth_controller.dart';
import 'package:hadikonus/features/profile/data/gender.dart';
import 'package:hadikonus/features/profile/data/profile_repository.dart';
import 'package:hadikonus/l10n/generated/app_localizations.dart';

/// Falla tarzı ayarlar listesi — profil düzenle / dil / çıkış burada.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _pickLanguage(BuildContext context, WidgetRef ref) async {
    final current = ref.read(localeControllerProvider);
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('Sistem dili'),
                trailing: current == null ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, 'system'),
              ),
              ListTile(
                title: const Text('Türkçe'),
                trailing: current?.languageCode == 'tr'
                    ? const Icon(Icons.check)
                    : null,
                onTap: () => Navigator.pop(context, 'tr'),
              ),
              ListTile(
                title: const Text('English'),
                trailing: current?.languageCode == 'en'
                    ? const Icon(Icons.check)
                    : null,
                onTap: () => Navigator.pop(context, 'en'),
              ),
            ],
          ),
        );
      },
    );
    if (picked == null) {
      return;
    }
    final locale = switch (picked) {
      'tr' => const Locale('tr'),
      'en' => const Locale('en'),
      _ => null,
    };
    await ref.read(localeControllerProvider.notifier).setLocale(locale);
  }

  String _languageLabel(Locale? locale) {
    return switch (locale?.languageCode) {
      'tr' => 'Türkçe',
      'en' => 'English',
      _ => 'Sistem',
    };
  }

  Future<void> _pickGender(BuildContext context, WidgetRef ref) async {
    final current = await ref.read(myGenderProvider.future);
    if (!context.mounted) {
      return;
    }
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Text(
                  'Cinsiyet',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                ),
              ),
              for (final g in ProfileGender.all)
                ListTile(
                  leading: Icon(
                    ProfileGender.icon(g),
                    color: ProfileGender.badgeColor(g),
                  ),
                  title: Text(ProfileGender.labelTr(g)),
                  subtitle: g == ProfileGender.male
                      ? const Text('Mik ses halkası: mavi')
                      : g == ProfileGender.female
                          ? const Text('Mik ses halkası: mor')
                          : null,
                  trailing: current == g ? const Icon(Icons.check) : null,
                  onTap: () => Navigator.pop(context, g),
                ),
            ],
          ),
        );
      },
    );
    if (picked == null) {
      return;
    }
    await persistMyGender(ref, picked);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final mode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeControllerProvider);
    final gender = ref.watch(myGenderProvider).value;
    final genderLabel = ProfileGender.labelTr(gender);
    final themeLabel = switch (mode) {
      ThemeMode.light => l10n.themeLight,
      ThemeMode.dark => l10n.themeDark,
      ThemeMode.system => l10n.themeSystem,
    };

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0E1116) : Colors.white;
    final fg = isDark ? Colors.white : Colors.black87;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        foregroundColor: fg,
        elevation: 0,
        title: Text(
          l10n.settingsTitle,
          style: TextStyle(fontWeight: FontWeight.w900, color: fg),
        ),
      ),
      body: ListView(
        children: [
          _SettingsTile(
            icon: Icons.person_outline,
            title: l10n.editProfile,
            dark: isDark,
            onTap: () => context.push(AppRoutes.editProfile),
          ),
          _SettingsTile(
            icon: Icons.wc_outlined,
            title: 'Cinsiyet',
            trailing: genderLabel,
            trailingColor: ProfileGender.badgeColor(gender),
            dark: isDark,
            onTap: () => unawaited(_pickGender(context, ref)),
          ),
          _SettingsTile(
            icon: Icons.shield_outlined,
            title: 'Hesap',
            trailing: 'Güvenli',
            trailingColor: isDark ? Colors.white54 : Colors.black45,
            dark: isDark,
            onTap: () => context.push(AppRoutes.editProfile),
          ),
          _SettingsTile(
            icon: Icons.language,
            title: 'Dil',
            trailing: _languageLabel(locale),
            dark: isDark,
            onTap: () => unawaited(_pickLanguage(context, ref)),
          ),
          _SettingsTile(
            icon: Icons.dark_mode_outlined,
            title: l10n.themeTitle,
            trailing: themeLabel,
            dark: isDark,
            onTap: () async {
              final next = await showModalBottomSheet<ThemeMode>(
                context: context,
                showDragHandle: true,
                backgroundColor: isDark ? const Color(0xFF1A1F27) : null,
                builder: (context) {
                  return SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final entry in [
                          (ThemeMode.system, l10n.themeSystem),
                          (ThemeMode.light, l10n.themeLight),
                          (ThemeMode.dark, l10n.themeDark),
                        ])
                          ListTile(
                            title: Text(entry.$2),
                            trailing: mode == entry.$1
                                ? const Icon(Icons.check)
                                : null,
                            onTap: () => Navigator.pop(context, entry.$1),
                          ),
                      ],
                    ),
                  );
                },
              );
              if (next != null) {
                await ref.read(themeModeProvider.notifier).setThemeMode(next);
              }
            },
          ),
          _SettingsTile(
            icon: Icons.lock_outline,
            title: 'Gizlilik',
            dark: isDark,
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Gizlilik ayarları yakında')),
              );
            },
          ),
          _SettingsTile(
            icon: Icons.person_off_outlined,
            title: 'Kara liste',
            dark: isDark,
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Kara liste yakında')),
              );
            },
          ),
          Divider(height: 24, color: isDark ? Colors.white12 : null),
          _SettingsTile(
            icon: Icons.layers_outlined,
            title: 'Sürüm',
            trailing: 'V1.0.0(1)',
            showChevron: false,
            dark: isDark,
            onTap: _noop,
          ),
          _SettingsTile(
            icon: Icons.cleaning_services_outlined,
            title: 'Önbelleği temizle',
            dark: isDark,
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Önbellek temizlendi')),
              );
            },
          ),
          const SizedBox(height: 28),
          Center(
            child: TextButton(
              key: const Key('sign-out'),
              onPressed: () async {
                await ref.read(authActionProvider.notifier).signOut();
                if (context.mounted) {
                  context.go(AppRoutes.login);
                }
              },
              child: Text(
                'Çıkış',
                style: TextStyle(
                  color: isDark ? const Color(0xFF80CBC4) : AppColors.tealDeep,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

void _noop() {}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.trailing,
    this.trailingColor,
    this.showChevron = true,
    this.dark = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final String? trailing;
  final Color? trailingColor;
  final bool showChevron;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final fg = dark ? Colors.white : Colors.black87;
    final muted = dark ? Colors.white54 : Colors.black45;
    final chevron = dark ? Colors.white38 : Colors.black38;
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: fg),
      title: Text(
        title,
        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: fg),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailing != null)
            Text(
              trailing!,
              style: TextStyle(
                color: trailingColor ?? muted,
                fontSize: 13,
              ),
            ),
          if (showChevron) ...[
            const SizedBox(width: 4),
            Icon(Icons.chevron_right, color: chevron),
          ],
        ],
      ),
    );
  }
}
