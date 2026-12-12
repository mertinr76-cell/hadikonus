import 'package:material_ui/material_ui.dart';

/// Uygulama genelinde cinsiyet sabitleri ve görsel yardımcıları.
abstract final class ProfileGender {
  static const unspecified = 'belirtilmedi';
  static const male = 'erkek';
  static const female = 'kadın';
  static const other = 'diğer';

  static const all = [unspecified, male, female, other];

  static String normalize(String? raw) {
    final v = (raw ?? '').trim().toLowerCase();
    return switch (v) {
      'erkek' || 'male' || 'm' || 'man' || 'boy' => male,
      'kadın' || 'kadin' || 'female' || 'f' || 'woman' || 'girl' => female,
      'diğer' || 'diger' || 'other' || 'nonbinary' => other,
      _ => unspecified,
    };
  }

  static String labelTr(String? raw) {
    return switch (normalize(raw)) {
      male => 'Erkek',
      female => 'Kadın',
      other => 'Diğer',
      _ => 'Belirtilmedi',
    };
  }

  static IconData icon(String? raw) {
    return switch (normalize(raw)) {
      male => Icons.male,
      female => Icons.female,
      other => Icons.transgender,
      _ => Icons.person_outline,
    };
  }

  /// Konuşma halkası: erkek mavi, kadın mor.
  static Color voiceRingColor(String? raw) {
    return switch (normalize(raw)) {
      male => const Color(0xFF40C4FF),
      female => const Color(0xFFCE93D8),
      other => const Color(0xFF80CBC4),
      _ => const Color(0xFFB0BEC5),
    };
  }

  static Color badgeColor(String? raw) {
    return switch (normalize(raw)) {
      male => const Color(0xFF29B6F6),
      female => const Color(0xFFBA68C8),
      other => const Color(0xFF26A69A),
      _ => const Color(0xFF90A4AE),
    };
  }

  static bool isMale(String? raw) => normalize(raw) == male;
  static bool isFemale(String? raw) => normalize(raw) == female;
}
