// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'HadiKonuş';

  @override
  String get appTagline => 'Voice Chat';

  @override
  String get splashLoading => 'Getting ready';

  @override
  String get homeTitle => 'Home';

  @override
  String get homeWelcome => 'Welcome';

  @override
  String homeHello(String name) {
    return 'Hello $name';
  }

  @override
  String get homeBody => 'Join live rooms, take a mic seat, and send gifts.';

  @override
  String get openSettings => 'Appearance settings';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get themeTitle => 'Appearance';

  @override
  String get themeHelp => 'This choice is remembered on this phone.';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Day';

  @override
  String get themeDark => 'Night';

  @override
  String get serverReady => 'Server settings are ready.';

  @override
  String get serverMissing =>
      'The server is not connected yet. Follow the steps in the project notes.';

  @override
  String get serverFailed =>
      'Server settings exist, but the connection failed. Check the address and key.';

  @override
  String get voiceWaiting => 'Voice rooms open in the next stage.';

  @override
  String get voiceReady =>
      'The voice key is ready. Rooms open in the next stage.';

  @override
  String get loginTitle => 'Sign in to your account';

  @override
  String get signupTitle => 'Create an account';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get passwordHint =>
      'At least 8 characters; uppercase and a special character help';

  @override
  String get displayNameLabel => 'Display name';

  @override
  String get usernameLabel => 'Username';

  @override
  String get bioLabel => 'About';

  @override
  String get emailInvalid => 'Enter a valid email';

  @override
  String get passwordTooShort => 'Password must be at least 8 characters';

  @override
  String get requiredField => 'This field is required';

  @override
  String get loginAction => 'Sign in';

  @override
  String get signupAction => 'Sign up';

  @override
  String get goToSignup => 'No account? Sign up';

  @override
  String get goToLogin => 'Already have an account? Sign in';

  @override
  String get pleaseWait => 'Please wait';

  @override
  String get checkEmail =>
      'We sent a confirmation link. Confirm it, then sign in.';

  @override
  String get navHome => 'Room';

  @override
  String get navGames => 'Games';

  @override
  String get navSocial => 'Moments';

  @override
  String get navMall => 'Shop';

  @override
  String get navWallet => 'Chat';

  @override
  String get navProfile => 'Me';

  @override
  String get socialTitle => 'Social';

  @override
  String get momentsTab => 'Wall';

  @override
  String get messagesTab => 'Messages';

  @override
  String get familyTab => 'Family';

  @override
  String get noMomentsYet => 'No posts yet.';

  @override
  String get newMomentTitle => 'New post';

  @override
  String get momentBodyHint => 'What\'s on your mind?';

  @override
  String get addPhoto => 'Add photo';

  @override
  String get photoSelected => 'Photo selected';

  @override
  String get publishAction => 'Publish';

  @override
  String get commentsTitle => 'Comments';

  @override
  String get commentHint => 'Write a comment';

  @override
  String get giftAction => 'Gift';

  @override
  String get giftSent => 'Gift sent';

  @override
  String get noMessagesYet => 'No direct messages yet.';

  @override
  String get newMessageTitle => 'New message';

  @override
  String get searchPeopleHint => 'Search by name or username';

  @override
  String get directMessageTitle => 'Direct message';

  @override
  String get startConversationHint => 'Send the first message.';

  @override
  String get messageHint => 'Write a message…';

  @override
  String get voiceNoteLabel => 'Voice note';

  @override
  String get imageUnavailable => 'Image unavailable';

  @override
  String get createFamilyTitle => 'Create family';

  @override
  String get createFamilyAction => 'Create family';

  @override
  String get familyNameLabel => 'Family name';

  @override
  String get createAction => 'Create';

  @override
  String get myFamilyTitle => 'My family';

  @override
  String get noFamilyYet => 'You are not in a family yet.';

  @override
  String get familiesTitle => 'Families';

  @override
  String get noFamiliesYet => 'No families yet.';

  @override
  String familyStats(int level, int members) {
    return 'Level $level · $members members';
  }

  @override
  String get joinAction => 'Join';

  @override
  String get cpTitle => 'CP';

  @override
  String get cpEmpty => 'No active CP. Formed with the Forever Bond gift.';

  @override
  String cpWith(String name) {
    return 'CP: $name';
  }

  @override
  String get startPkAction => 'Start PK';

  @override
  String get leaderboardTitle => 'Leaderboard';

  @override
  String get leaderboardEmpty => 'No scores yet.';

  @override
  String get wealthDaily => 'Wealth · day';

  @override
  String get wealthWeekly => 'Wealth · week';

  @override
  String get popularityDaily => 'Popularity · day';

  @override
  String get popularityWeekly => 'Popularity · week';

  @override
  String get roomGamesTitle => 'Room games';

  @override
  String get roomGamesHelp =>
      'Dice 4-5 pays x2, 6 pays x4. Luck pays by score.';

  @override
  String get stakeLabel => 'Stake';

  @override
  String get diceGame => 'Dice';

  @override
  String get luckGame => 'Luck';

  @override
  String diceResult(int roll, int payout) {
    return 'Dice $roll · +$payout coins';
  }

  @override
  String luckResult(int score, int payout) {
    return 'Score $score · +$payout coins';
  }

  @override
  String get coinsLabel => 'Coins';

  @override
  String get diamondsLabel => 'Diamonds';

  @override
  String get claimDailyReward => 'Claim daily reward';

  @override
  String dailyRewardSuccess(int coins) {
    return 'You earned $coins coins';
  }

  @override
  String get roomsComingSoon => 'Voice rooms are open.';

  @override
  String get liveRoomsTitle => 'Live rooms';

  @override
  String get noRoomsYet => 'No open rooms yet. Create the first one.';

  @override
  String get createRoomTitle => 'New voice room';

  @override
  String get createRoomAction => 'Create room';

  @override
  String get roomTitleLabel => 'Room name';

  @override
  String get roomAnnouncementLabel => 'Announcement';

  @override
  String get seatCountLabel => 'Seat count';

  @override
  String get roomLookLabel => 'Room look';

  @override
  String get roomMusicOptional => 'Music link (optional)';

  @override
  String get roomMusicHelp => 'Leave empty for now. Used later for room music.';

  @override
  String get changeRoomLook => 'Look and music';

  @override
  String get bgNight => 'Night';

  @override
  String get bgShore => 'Shore';

  @override
  String get bgNeon => 'Neon';

  @override
  String get bgRose => 'Rose';

  @override
  String get seatsEight => '8 seats';

  @override
  String get seatsTwelve => '12 seats';

  @override
  String get roomPasswordOptional => 'Password (optional)';

  @override
  String get roomPasswordHelp => 'Leave empty to keep the room public.';

  @override
  String get roomPasswordTitle => 'Room password';

  @override
  String get joinRoomAction => 'Join room';

  @override
  String roomSeatSummary(int count) {
    return '$count seats';
  }

  @override
  String get roomTitleFallback => 'Voice room';

  @override
  String get voiceOnMic => 'On mic · noise reduction on';

  @override
  String get voiceListening => 'Listening';

  @override
  String get voiceOffline => 'Voice is offline';

  @override
  String get roomChatHint => 'Say something…';

  @override
  String get sendGiftTitle => 'Send a gift';

  @override
  String get sendGiftAction => 'Send';

  @override
  String get receiverLabel => 'Receiver';

  @override
  String get noGiftReceiver => 'No other member to gift.';

  @override
  String get luckyPacketTitle => 'Lucky packet';

  @override
  String get packetCoinsLabel => 'Total coins';

  @override
  String get packetCountLabel => 'How many shares';

  @override
  String get sendPacketAction => 'Drop packet';

  @override
  String claimPacketChip(int left) {
    return 'Packet · $left left';
  }

  @override
  String packetClaimSuccess(int coins) {
    return 'You earned $coins coins';
  }

  @override
  String get membersTitle => 'People in room';

  @override
  String get roleOwner => 'Owner';

  @override
  String get roleAdmin => 'Room admin';

  @override
  String get roleMember => 'Member';

  @override
  String get makeAdmin => 'Make room admin';

  @override
  String get makeMember => 'Make member';

  @override
  String get muteAction => 'Mute';

  @override
  String get unmuteAction => 'Unmute';

  @override
  String get kickAction => 'Kick';

  @override
  String get banFromRoomAction => 'Ban from room';

  @override
  String get setRoomPassword => 'Set password';

  @override
  String get clearRoomPassword => 'Clear password';

  @override
  String get closeRoomAction => 'Close room';

  @override
  String get cancelAction => 'Cancel';

  @override
  String get systemLabel => 'System';

  @override
  String get mallTitle => 'Mall';

  @override
  String get mallProducts => 'Products';

  @override
  String get nobleTitle => 'Noble';

  @override
  String get buyAction => 'Buy';

  @override
  String get ownedLabel => 'Owned';

  @override
  String get freeLabel => 'Free';

  @override
  String get purchaseSuccess => 'Purchased';

  @override
  String get nobleSuccess => 'Noble card is active';

  @override
  String get daysLabel => 'days';

  @override
  String get seeVisitorsPerk => 'See visitors';

  @override
  String get kindBubble => 'Bubble';

  @override
  String get kindFrame => 'Frame';

  @override
  String get kindEntrance => 'Entrance';

  @override
  String get kindTheme => 'Room theme';

  @override
  String get kindLuckyId => 'Lucky ID';

  @override
  String get walletTitle => 'Wallet';

  @override
  String get convertTitle => 'Convert diamonds to coins';

  @override
  String get convertHelp =>
      'Default rate: 10 diamonds ≈ 1 coin. Leftover diamonds stay in the wallet.';

  @override
  String get convertAction => 'Convert';

  @override
  String convertSuccess(int coins) {
    return '$coins coins were added';
  }

  @override
  String get invalidAmount => 'Enter a valid amount';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileMissing => 'Profile not found';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get saveAction => 'Save';

  @override
  String get signOut => 'Sign out';

  @override
  String get levelLabel => 'Level';

  @override
  String get luckyIdLabel => 'Lucky ID';

  @override
  String get coverPhotoLabel => 'Cover photo';

  @override
  String get avatarPhotoLabel => 'Profile photo';

  @override
  String get changeCoverPhoto => 'Choose cover';

  @override
  String get changeAvatarPhoto => 'Choose profile photo';

  @override
  String get profileIdHelp =>
      'Numeric ID is public. A lucky short ID shows as a colored badge when set.';

  @override
  String get partyFab => '+ PARTY';

  @override
  String get popularRoomsTab => 'Popular';

  @override
  String homeAnnounceBanner(String name) {
    return 'Hi $name · join rooms, send gifts, climb the ranks';
  }

  @override
  String get lockedRoomTag => 'Locked';

  @override
  String get hubShop => 'Item shop';

  @override
  String get hubNoble => 'Noble';

  @override
  String get hubLevel => 'Level';

  @override
  String get hubFamily => 'Family';

  @override
  String get hubAchievement => 'Achievements';

  @override
  String get hubGames => 'Games';

  @override
  String get popularGamesTitle => 'Popular social games';

  @override
  String get gameRoomsTitle => 'Game rooms';

  @override
  String get waitingLabel => 'Waiting';

  @override
  String get specialIdTitle => 'Special ID';

  @override
  String get specialIdCurrent => 'Your current ID';

  @override
  String get specialIdHelp =>
      'Normal IDs are free numbers. Special IDs are bought with coins from the market.';

  @override
  String get specialIdCatalog => 'Market catalog';

  @override
  String get specialIdCustomTitle => 'Create your special ID';

  @override
  String get specialIdCustomHelp =>
      '3-8 letters/digits. Default price: 100,000,000 coins.';

  @override
  String get specialIdCustomHint => 'Special ID';

  @override
  String get specialIdBuyCustom => 'Buy for 100M coins';

  @override
  String get specialIdBought => 'Special ID purchased';
}
