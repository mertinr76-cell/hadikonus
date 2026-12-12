import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';

abstract final class AppTheme {
  static ThemeData get light => _build(
    ColorScheme.fromSeed(
      seedColor: AppColors.teal,
      brightness: Brightness.light,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
      primary: AppColors.tealDeep,
      secondary: AppColors.coral,
      tertiary: AppColors.goldDeep,
      surface: AppColors.paper,
      onSurface: AppColors.ink,
    ),
  );

  static ThemeData get dark => _build(
    ColorScheme.fromSeed(
      seedColor: AppColors.nightTeal,
      brightness: Brightness.dark,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
      primary: AppColors.teal,
      secondary: AppColors.coral,
      tertiary: AppColors.nightGold,
      surface: const Color(0xFF0E1116),
      onSurface: Colors.white,
      surfaceContainerHighest: const Color(0xFF1E242E),
      surfaceContainerHigh: const Color(0xFF171B22),
      surfaceContainer: const Color(0xFF141820),
    ),
  );

  static ThemeData _build(ColorScheme scheme) {
    final dark = scheme.brightness == Brightness.dark;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
    );
    final selectedNav = dark ? AppColors.teal : AppColors.tealDeep;
    final mutedNav = dark ? const Color(0xFF9AA3B2) : const Color(0xFF999999);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      dialogTheme: DialogThemeData(
        backgroundColor: dark ? const Color(0xFF1A1F27) : Colors.white,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: dark ? const Color(0xFF1A1F27) : Colors.white,
        modalBackgroundColor: dark ? const Color(0xFF1A1F27) : Colors.white,
      ),
      dividerTheme: DividerThemeData(
        color: dark ? Colors.white12 : Colors.black12,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: dark ? Colors.white70 : null,
        textColor: dark ? Colors.white : null,
      ),
      appBarTheme: AppBarThemeData(
        backgroundColor: dark ? const Color(0xFF171B22) : Colors.white,
        foregroundColor: scheme.onSurface,
        centerTitle: true,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: dark ? const Color(0xFF171B22) : Colors.white,
        shape: shape,
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.coral,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: dark ? const Color(0xFF12161C) : Colors.white,
        indicatorColor: AppColors.teal.withValues(alpha: dark ? 0.28 : 0.2),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
            color: selected ? selectedNav : mutedNav,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? selectedNav : mutedNav,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? const Color(0xFF1E242E) : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(
            color: AppColors.teal.withValues(alpha: 0.35),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: AppColors.tealDeep, width: 1.4),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          visualDensity: VisualDensity.standard,
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ),
    );
  }
}
