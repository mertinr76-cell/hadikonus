#!/usr/bin/env bash
# Yerel Postgres'te migration'ları temiz bir veritabanına uygular ve kontrol eder.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DB_NAME="${HADIKONUS_DB:-hadikonus_check}"

sudo -u postgres psql -v ON_ERROR_STOP=1 -c "SELECT 1 FROM pg_database WHERE datname = '${DB_NAME}'" \
  | grep -q 1 \
  && sudo -u postgres psql -v ON_ERROR_STOP=1 -c "DROP DATABASE ${DB_NAME};"

sudo -u postgres psql -v ON_ERROR_STOP=1 -c "CREATE DATABASE ${DB_NAME};"

for file in "$ROOT"/supabase/migrations/*.sql; do
  echo "Uygulanıyor: $(basename "$file")"
  sudo -u postgres psql -v ON_ERROR_STOP=1 -d "$DB_NAME" -f "$file"
done

echo "Kontrol ediliyor"
sudo -u postgres psql -v ON_ERROR_STOP=1 -d "$DB_NAME" -f "$ROOT/supabase/tests/verify.sql"
echo "Veritabanı kontrolü tamam"
