/// Falla zip cache’den alınan asset yolları.
abstract final class FallaAssets {
  static const roomSkins = 'assets/imported/room_skins';
  static const games = 'assets/imported/games';
  static const frames = 'assets/imported/frames';
  static const seatFx = 'assets/imported/seat_fx';
  static const effects = 'assets/imported/effects';
  static const svip = 'assets/imported/svip';

  // —— Oda alt bar / krom ——
  static const bottomMenu = '$roomSkins/skin_room_ic_bottom_menu.png';
  static const bottomSoundOpen = '$roomSkins/skin_room_ic_bottom_sound_open.png';
  static const bottomSoundClose =
      '$roomSkins/skin_room_ic_bottom_sound_close.png';
  static const bottomEmoji = '$roomSkins/skin_room_ic_bottom_emoji_normal.png';
  static const bottomIm = '$roomSkins/skin_room_ic_bottom_im_message.png';
  static const bottomTalkOpen = '$roomSkins/skin_room_ic_bottom_talk_open.png';
  static const bottomTalkClose =
      '$roomSkins/skin_room_ic_bottom_talk_close_normal.png';
  static const micLock = '$roomSkins/skin_room_ic_micseat_lock.png';
  static const micUnlock = '$roomSkins/skin_room_ic_micseat_unlock.png';
  static const micMute = '$roomSkins/skin_room_ic_micseat_mute.png';
  static const gameBox = '$roomSkins/skin_room_ic_game_box.png';
  static const share = '$roomSkins/skin_room_ic_share.png';
  static const exit = '$roomSkins/skin_room_ic_exit.png';
  static const members = '$roomSkins/skin_room_ic_members.png';
  static const inputBgLong =
      '$roomSkins/skin_room_bg_bottom_input_message_long.png';

  static const giftPoster = '$effects/gift_burst_poster.png';
  static const flash = '$effects/flash_1706.png';

  static const gameZar = '$games/game28_main.png';
  static const gameSans = '$games/game21_logo.png';
  static const gameLudo = '$games/game100_logo.png';
  static const gameUno = '$games/game29_logo.png';
  static const gameDomino = '$games/game28_bg.png';
  static const gameOkey = '$games/game28_rank.png';
  static const gameBtn = '$games/game28_btn.png';
  static const gameWin = '$games/game28_win.png';

  static String frameAt(int i) =>
      '$frames/frame_${i.toString().padLeft(2, '0')}.png';
  static String seatFxAt(int i) =>
      '$seatFx/seat_${i.toString().padLeft(2, '0')}.png';
  static String svipCover(int level) => '$svip/svip${level}_cover.png';
}
