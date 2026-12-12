import 'package:material_ui/material_ui.dart';

IconData familyEmblemIcon(String key) {
  return switch (key) {
    'star' => Icons.star_rounded,
    'fire' => Icons.local_fire_department_rounded,
    'moon' => Icons.nightlight_round,
    'wolf' => Icons.pets_rounded,
    'rose' => Icons.local_florist_rounded,
    'sword' => Icons.gavel_rounded,
    'diamond' => Icons.diamond_rounded,
    _ => Icons.workspace_premium_rounded,
  };
}
