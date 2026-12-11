class ShopProduct {
  const ShopProduct({
    required this.id,
    required this.code,
    required this.kind,
    required this.nameTr,
    required this.nameEn,
    required this.coinPrice,
    required this.diamondPrice,
    this.assetKey,
    this.luckyId,
  });

  final String id;
  final String code;
  final String kind;
  final String nameTr;
  final String nameEn;
  final int coinPrice;
  final int diamondPrice;
  final String? assetKey;
  final String? luckyId;

  bool get isFree => coinPrice == 0 && diamondPrice == 0;

  factory ShopProduct.fromJson(Map<String, dynamic> json) {
    return ShopProduct(
      id: json['id'] as String,
      code: json['code'] as String,
      kind: json['kind'] as String,
      nameTr: json['name_tr'] as String,
      nameEn: json['name_en'] as String,
      coinPrice: (json['coin_price'] as num?)?.toInt() ?? 0,
      diamondPrice: (json['diamond_price'] as num?)?.toInt() ?? 0,
      assetKey: json['asset_key'] as String?,
      luckyId: json['lucky_id'] as String?,
    );
  }
}

class NobleTier {
  const NobleTier({
    required this.id,
    required this.code,
    required this.nameTr,
    required this.nameEn,
    required this.rank,
    required this.coinPrice,
    required this.durationDays,
    required this.seeVisitors,
  });

  final String id;
  final String code;
  final String nameTr;
  final String nameEn;
  final int rank;
  final int coinPrice;
  final int durationDays;
  final bool seeVisitors;

  factory NobleTier.fromJson(Map<String, dynamic> json) {
    return NobleTier(
      id: json['id'] as String,
      code: json['code'] as String,
      nameTr: json['name_tr'] as String,
      nameEn: json['name_en'] as String,
      rank: (json['rank'] as num?)?.toInt() ?? 1,
      coinPrice: (json['coin_price'] as num?)?.toInt() ?? 0,
      durationDays: (json['duration_days'] as num?)?.toInt() ?? 30,
      seeVisitors: json['see_visitors'] as bool? ?? false,
    );
  }
}

class InventoryItem {
  const InventoryItem({required this.productId, required this.source});

  final String productId;
  final String source;

  factory InventoryItem.fromJson(Map<String, dynamic> json) {
    return InventoryItem(
      productId: json['product_id'] as String,
      source: (json['source'] as String?) ?? 'purchase',
    );
  }
}
