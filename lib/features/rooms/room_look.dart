import 'package:material_ui/material_ui.dart';

/// Oda arka plan anahtarları ve renkleri.
class RoomLook {
  const RoomLook._();

  static const keys = ['night', 'shore', 'neon', 'rose'];

  static List<Color> colorsFor(String? key) {
    switch (key) {
      case 'shore':
        return const [Color(0xFF0B3D4A), Color(0xFF145A63), Color(0xFF1B2E2A)];
      case 'neon':
        return const [Color(0xFF1A0B2E), Color(0xFF2A1550), Color(0xFF0E1A28)];
      case 'rose':
        return const [Color(0xFF3A1424), Color(0xFF5A1E34), Color(0xFF1A1218)];
      case 'night':
      default:
        return const [Color(0xFF2A1520), Color(0xFF161116), Color(0xFF0E1A18)];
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
