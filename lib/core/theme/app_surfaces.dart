import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';

/// Tema yüzeyleri — Gece seçilince tüm uygulamada aynı dil.
class AppSurfaces {
  AppSurfaces._(this.scheme);

  factory AppSurfaces.of(BuildContext context) {
    return AppSurfaces._(Theme.of(context).colorScheme);
  }

  final ColorScheme scheme;

  bool get isDark => scheme.brightness == Brightness.dark;

  /// Ana sayfa / liste zemini
  Color get page =>
      isDark ? const Color(0xFF0E1116) : const Color(0xFFF3F5F8);

  /// Kart / AppBar yüzeyi
  Color get card => isDark ? const Color(0xFF171B22) : Colors.white;

  /// İkincil panel (chip, tile iç)
  Color get panel =>
      isDark ? const Color(0xFF1E242E) : const Color(0xFFF5F6F8);

  Color get ink => isDark ? Colors.white : AppColors.ink;

  Color get muted => isDark ? Colors.white54 : Colors.black54;

  Color get faint => isDark ? Colors.white38 : Colors.black38;

  Color get divider => isDark ? Colors.white12 : Colors.black12;

  Color get navBar => isDark ? const Color(0xFF12161C) : Colors.white;

  Color get sheet => isDark ? const Color(0xFF1A1F27) : Colors.white;
}
