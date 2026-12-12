/// Falla tarzı SVIP: çekim (yükleme) puanı birikince seviye atlar.
/// Eşikler ekran kaydındaki ilerleme mantığına yakın (SVIP1→2 ≈ +183700).
class SvipTier {
  const SvipTier({
    required this.level,
    required this.minPoints,
    required this.nameTr,
  });

  final int level;
  final int minPoints;
  final String nameTr;
}

const kSvipTiers = <SvipTier>[
  SvipTier(level: 1, minPoints: 50000, nameTr: 'SVIP 1'),
  SvipTier(level: 2, minPoints: 250000, nameTr: 'SVIP 2'),
  SvipTier(level: 3, minPoints: 600000, nameTr: 'SVIP 3'),
  SvipTier(level: 4, minPoints: 1200000, nameTr: 'SVIP 4'),
  SvipTier(level: 5, minPoints: 2500000, nameTr: 'SVIP 5'),
  SvipTier(level: 6, minPoints: 5000000, nameTr: 'SVIP 6'),
  SvipTier(level: 7, minPoints: 10000000, nameTr: 'SVIP 7'),
  SvipTier(level: 8, minPoints: 20000000, nameTr: 'SVIP 8'),
  SvipTier(level: 9, minPoints: 40000000, nameTr: 'SVIP 9'),
  SvipTier(level: 10, minPoints: 80000000, nameTr: 'SVIP 10'),
];

int svipLevelForPoints(int points) {
  var level = 0;
  for (final tier in kSvipTiers) {
    if (points >= tier.minPoints) {
      level = tier.level;
    }
  }
  return level;
}

SvipTier? svipTierAt(int level) {
  for (final tier in kSvipTiers) {
    if (tier.level == level) {
      return tier;
    }
  }
  return null;
}

/// Bir sonraki seviye için kalan puan; zaten 10 ise 0.
int _atLeast(int value, int min) => value < min ? min : value;

int _atMost(int value, int max) => value > max ? max : value;

({int current, int nextMin, int remaining, double progress}) svipProgress(
  int points,
) {
  final level = svipLevelForPoints(points);
  if (level >= 10) {
    final last = kSvipTiers.last.minPoints;
    return (current: points, nextMin: last, remaining: 0, progress: 1);
  }
  final next = kSvipTiers.firstWhere((t) => t.level == level + 1);
  final prevMin =
      level == 0 ? 0 : kSvipTiers.firstWhere((t) => t.level == level).minPoints;
  // Web (JS) bit kaydırmalarında 1<<62 bozulur; sabit clamp kullanma.
  final span = _atLeast(next.minPoints - prevMin, 1);
  final into = _atMost(_atLeast(points - prevMin, 0), span);
  return (
    current: points,
    nextMin: next.minPoints,
    remaining: _atLeast(next.minPoints - points, 0),
    progress: into / span,
  );
}

/// Seviyeye göre açılan haklar (UI vitrini).
List<(String, String)> svipPerksForLevel(int level) {
  const all = <(String, String, int)>[
    ('SVIP özel logosu', 'workspace_premium', 1),
    ('Özel araç ve çerçeve', 'directions_car', 1),
    ('Sohbet ifadeleri', 'emoji_emotions', 1),
    ('Altın bonusu', 'monetization_on', 2),
    ('Kolay seviye koruma', 'shield', 2),
    ('Resimli oda duyurusu', 'campaign', 3),
    ('Daha fazla yakın ilişki', 'favorite', 3),
    ('Oda listesinde üste pin', 'push_pin', 4),
    ('Mikrofona özel animasyon', 'mic', 4),
    ('SVIP özel madalyası', 'military_tech', 5),
    ('Yakınlık puanı hızlandırma', 'speed', 5),
    ('Özel oda dinamik arka plan', 'wallpaper', 6),
    ('Özel şanslı paket', 'card_giftcard', 7),
    ('Anonim ziyaret', 'visibility_off', 8),
    ('Özel harf ID hakkı', 'abc', 9),
    ('Tam aristokrasi seti', 'auto_awesome', 10),
  ];
  return [
    for (final p in all)
      if (p.$3 <= level) (p.$1, p.$2),
  ];
}
