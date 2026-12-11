import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:hadikonus/core/config/env_config.dart';

final envConfigProvider = Provider<EnvConfig>((ref) => EnvConfig.empty);
