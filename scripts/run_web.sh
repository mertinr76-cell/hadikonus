#!/usr/bin/env bash
# Flutter web'i .env anahtarlarıyla derler ve 8080'de açar.
set -euo pipefail
cd "$(dirname "$0")/.."

PORT="${PORT:-8080}"

if [[ ! -f .env ]]; then
  echo "Hata: .env yok. Önce cp .env.example .env yapıp anahtarları yaz."
  exit 1
fi

echo "Web derleniyor (port $PORT)…"
flutter build web --release --dart-define-from-file=.env

echo "http://localhost:$PORT"
cd build/web
exec python3 -m http.server "$PORT" --bind 0.0.0.0
