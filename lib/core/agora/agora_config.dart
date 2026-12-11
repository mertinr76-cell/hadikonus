import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:hadikonus/core/config/env_provider.dart';

/// Ses motorunun kimliği. Oda sesi 3. aşamada bağlanır.
/// Gürültü engelleme de o aşamada, Agora ayarı olarak açılacak.
class AgoraConfig {
  const AgoraConfig({required this.appId});

  final String appId;

  bool get isConfigured => appId.trim().isNotEmpty && !appId.contains('YOUR_');
}

final agoraConfigProvider = Provider<AgoraConfig>((ref) {
  return AgoraConfig(appId: ref.watch(envConfigProvider).agoraAppId);
});
