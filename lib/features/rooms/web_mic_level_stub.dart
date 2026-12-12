/// IO / non-web stub — mik seviye ölçümü yok.
class WebMicLevelMonitor {
  Future<bool> start(void Function(int volume) onLevel) async => false;

  Future<void> stop() async {}
}
