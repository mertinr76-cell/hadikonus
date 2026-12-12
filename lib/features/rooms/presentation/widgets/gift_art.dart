import 'package:material_ui/material_ui.dart';

import 'package:hadikonus/core/theme/app_colors.dart';

/// Hediye görseli: yerel asset varsa onu, yoksa emoji/gradient fallback.
class GiftArt extends StatelessWidget {
  const GiftArt({
    super.key,
    this.assetKey,
    this.size = 48,
    this.isFullscreen = false,
  });

  final String? assetKey;
  final double size;
  final bool isFullscreen;

  static const _files = <String, String>{
    'tea': 'assets/gifts/tea.jpg',
    'rose': 'assets/gifts/rose.jpg',
    'heart': 'assets/gifts/heart.jpg',
    'cp_heart': 'assets/gifts/heart.jpg',
    'love': 'assets/gifts/heart.jpg',
    'crown': 'assets/gifts/crown.jpg',
    'lion': 'assets/gifts/lion.jpg',
    'car': 'assets/gifts/car.jpg',
    'lambo': 'assets/gifts/car.jpg',
    'ferrari': 'assets/gifts/car.jpg',
    'castle': 'assets/gifts/castle.jpg',
    'rocket': 'assets/gifts/rocket.jpg',
    'jet': 'assets/gifts/jet.jpg',
    'yacht': 'assets/gifts/yacht.jpg',
    'ring': 'assets/gifts/ring.jpg',
    'champagne': 'assets/gifts/champagne.jpg',
    'heli': 'assets/gifts/heli.jpg',
    'cupid': 'assets/gifts/cupid.jpg',
    'bear': 'assets/gifts/bear.jpg',
    'swan': 'assets/gifts/swan.jpg',
    'marry': 'assets/gifts/marry.jpg',
  };

  static const _emoji = <String, String>{
    'coffee': '☕',
    'oud': '🎸',
    'lighter': '🔥',
    'perfume': '🧴',
    'flower': '💐',
    'kiss': '💋',
    'cake': '🎂',
    'cash': '💵',
    'bond': '💞',
    'roses': '🌹',
    'eternal': '💖',
    'friends': '🤝',
    'letter': '💌',
    'necklace': '📿',
    'dance': '💃',
    'island': '🏝️',
    'ticket': '🎟️',
    'star': '⭐',
    'toy_party': '🧸',
    'rabbit': '🐰',
    'ayasofya': '🕌',
    'maiden': '🗼',
    'bayterek': '🏛️',
    'samarkand': '🏯',
    'flame': '🔥',
    'monument': '🗽',
    'balloon': '🎈',
  };

  static String? fileFor(String? key) {
    if (key == null || key.isEmpty) {
      return null;
    }
    return _files[key];
  }

  static String emojiFor(String? key) {
    if (key == null) {
      return '🎁';
    }
    return _emoji[key] ?? '🎁';
  }

  @override
  Widget build(BuildContext context) {
    final file = fileFor(assetKey);
    if (file != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.18),
        child: Image.asset(
          file,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _EmojiFallback(
            emoji: emojiFor(assetKey),
            size: size,
            fancy: isFullscreen,
          ),
        ),
      );
    }
    return _EmojiFallback(
      emoji: emojiFor(assetKey),
      size: size,
      fancy: isFullscreen,
    );
  }
}

class _EmojiFallback extends StatelessWidget {
  const _EmojiFallback({
    required this.emoji,
    required this.size,
    required this.fancy,
  });

  final String emoji;
  final double size;
  final bool fancy;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: SweepGradient(
          colors: fancy
              ? const [
                  AppColors.nightGold,
                  AppColors.coral,
                  AppColors.teal,
                  AppColors.nightGold,
                ]
              : const [
                  Color(0xFF37474F),
                  Color(0xFF00897B),
                  Color(0xFF37474F),
                ],
        ),
      ),
      child: Text(emoji, style: TextStyle(fontSize: size * 0.42)),
    );
  }
}

/// Taht koltuk görseli.
class ThroneSeatArt extends StatelessWidget {
  const ThroneSeatArt({super.key, this.size = 56});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: Image.asset(
        'assets/seats/throne.jpg',
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Icon(
          Icons.chair,
          color: const Color(0xFFFF80AB),
          size: size * 0.45,
        ),
      ),
    );
  }
}
