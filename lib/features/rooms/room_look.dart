import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';

/// Oda arka plan anahtarları — Falla tarzı koyu salon paletleri.
class RoomLook {
  const RoomLook._();

  static const keys = ['night', 'shore', 'neon', 'rose'];

  static List<Color> colorsFor(String? key) {
    switch (key) {
      case 'shore':
        return const [Color(0xFF071820), Color(0xFF0E3038), Color(0xFF0A1412)];
      case 'neon':
        return const [Color(0xFF14081F), Color(0xFF2A0F3D), Color(0xFF0A1018)];
      case 'rose':
        return const [Color(0xFF2A0A14), Color(0xFF4A1424), Color(0xFF12080C)];
      case 'night':
      default:
        return const [
          AppColors.night,
          AppColors.nightPanel,
          Color(0xFF12080A),
        ];
    }
  }

  static String labelTr(String key) {
    switch (key) {
      case 'shore':
        return 'Sahil';
      case 'neon':
        return 'Neon';
      case 'rose':
        return 'Gül';
      case 'night':
      default:
        return 'Gece';
    }
  }

  static String labelEn(String key) {
    switch (key) {
      case 'shore':
        return 'Shore';
      case 'neon':
        return 'Neon';
      case 'rose':
        return 'Rose';
      case 'night':
      default:
        return 'Night';
    }
  }
}
