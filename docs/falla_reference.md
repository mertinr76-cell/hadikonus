# Falla.zip referans analizi

Kaynak: kullanıcı Drive’dan verdiği `Falla.zip` (≈42 MB).

## Bu zip nedir?

Flutter/Figma tasarım paketi **değil**. Android uygulama veri önbelleği:

`com.juhaoliao.vochat` → Falla / VoChat istemcisinin cihaz cache’i.

İçerik özeti:

| Klasör | Ne var |
|--------|--------|
| `cache/room_skin_resource` | Oda alt çubuğu + koltuk ikonları (PNG/SVGA) |
| `cache/seatEffect` | Koltuk aura/efekt SVGA |
| `cache/headers` | Avatar çerçeve SVGA |
| `cache/giftMp4` / `flash` | Tam ekran hediye animasyonları |
| `cache/redPackageResourceCache` | Şans paketi / SVIP kapak-spin-winner MP4 |
| `cache/drivers` | Giriş arabası MP4 |
| `cache/game_cache` | Mini oyun (Cocos) paketleri |
| `cache/chat_log` | Uygulama logları (`api.apifalla.com`) |
| `files/agorasdk*.log` | Agora ses logları |

## Telif notu

Bu dosyalar Falla’nın ticari varlıklarıdır. HadiKonuş deposuna **SVG A / MP4 / PNG / oyun paketleri kopyalanmaz**.  
Alınan şey: **ürün dili, ekran düzeni, özellik haritası ve renk/atmosfer**.

## Uygulamaya yansıyan dil

1. **Karanlık salon** — siyah zemin, mercan/kırmızı vurgu, metalik altın çerçeve.
2. **Oda alt çubuğu** — yuvarlak aksiyon düğmeleri + uzun altın kenarlı sohbet kapsülü.
3. **Mikrofon koltuğu** — dairesel altın halka; kilit/mute ayrı ikon dili.
4. **Katmanlı efektler** — hediye flash, koltuk efekti, çerçeve (bizde Flutter overlay/widget).
5. **Ekonomi gösterisi** — hediye, şans paketi, oyun kutusu alt çubukta erişilir.

## HadiKonuş eşlemesi

| Falla cache | HadiKonuş |
|-------------|-----------|
| room_skin bottom bar | `room_screen` alt araç çubuğu |
| micseat lock/unlock | `_SeatTile` altın halka + kilit |
| gift / flash | `GiftBurstOverlay` |
| red package | şans paketi akışı |
| game_cache | oda oyunları sheet |
| headers / seatEffect | sonraki aşama: çerçeve & aura (kendi asset) |
| drivers | giriş efekti (mağaza `entrance`) |
