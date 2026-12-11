#!/usr/bin/env bash
# Uygulamayı açar. .env varsa anahtarları derlemeye ekler.
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ -f .env ]]; then
  exec flutter run --dart-define-from-file=.env "$@"
fi

echo "Uyarı: .env yok. Uygulama sunucusuz açılacak."
echo "Bağlamak için gerçek anahtarları .env dosyasına yaz."
exec flutter run "$@"
