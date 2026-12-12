import 'package:flutter_riverpod/flutter_riverpod.dart';

class HeldRoom {
  const HeldRoom({
    required this.roomId,
    required this.title,
  });

  final String roomId;
  final String title;
}

class HeldRoomController extends Notifier<HeldRoom?> {
  @override
  HeldRoom? build() => null;

  void hold(HeldRoom room) => state = room;

  void clear() => state = null;
}

/// Küçültülmüş (PiP) oda — odadan çıkmadan uygulamada gezinmek için.
final heldRoomProvider =
    NotifierProvider<HeldRoomController, HeldRoom?>(HeldRoomController.new);
