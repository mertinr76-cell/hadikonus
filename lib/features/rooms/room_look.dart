import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';

/// Oda arka plan temaları — ücretsiz görsel seçenekler.
class RoomLook {
  const RoomLook._();

  static const keys = [
    'raven',
    'ocean',
    'neon',
    'rose',
    'palace',
    'forest',
    'galaxy',
    'desert',
    'aurora',
    'sakura',
  ];

  static String? assetFor(String? key) {
    final k = key == null || key.isEmpty ? 'raven' : key;
    // Eski anahtarlar → yeni görseller
    final mapped = switch (k) {
      'night' => 'raven',
      'shore' => 'ocean',
      _ => k,
    };
    if (!keys.contains(mapped)) {
      return 'assets/themes/raven.jpg';
    }
    return 'assets/themes/$mapped.jpg';
  }

  static List<Color> colorsFor(String? key) {
    switch (key) {
      case 'ocean':
      case 'shore':
        return const [Color(0xFF071820), Color(0xFF0E3038), Color(0xFF0A1412)];
      case 'neon':
        return const [Color(0xFF14081F), Color(0xFF2A0F3D), Color(0xFF0A1018)];
      case 'rose':
        return const [Color(0xFF2A0A14), Color(0xFF4A1424), Color(0xFF12080C)];
      case 'palace':
        return const [Color(0xFF1A1208), Color(0xFF3A2A10), Color(0xFF0E0A06)];
      case 'forest':
        return const [Color(0xFF06140C), Color(0xFF0E2A18), Color(0xFF040A06)];
      case 'galaxy':
        return const [Color(0xFF060818), Color(0xFF12183A), Color(0xFF04060E)];
      case 'desert':
        return const [Color(0xFF1A1008), Color(0xFF3A2410), Color(0xFF0E0804)];
      case 'aurora':
        return const [Color(0xFF061418), Color(0xFF0E2830), Color(0xFF040A0C)];
      case 'sakura':
        return const [Color(0xFF1A0810), Color(0xFF3A1424), Color(0xFF0C0608)];
      case 'raven':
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
    return switch (key) {
      'ocean' || 'shore' => 'Okyanus',
      'neon' => 'Neon',
      'rose' => 'Gül',
      'palace' => 'Saray',
      'forest' => 'Orman',
      'galaxy' => 'Galaksi',
      'desert' => 'Çöl',
      'aurora' => 'Aurora',
      'sakura' => 'Sakura',
      'raven' || 'night' => 'Kuzgun',
      _ => key,
    };
  }

  static String labelEn(String key) => labelTr(key);
}
