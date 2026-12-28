#!/bin/sh
# Memperbarui kasir di Synology: ambil versi terbaru dari GitHub, lalu jalankan
# file pembaruan database (supabase/NNN_*.sql) yang belum pernah dijalankan.
# Jadwalkan di DSM → Panel Kontrol → Penjadwal Tugas (mis. tiap malam), atau jalankan manual:
#   sh /volume1/docker/kasir/synology/perbarui.sh
# Pada pemasangan pertama (database kosong) skrip ini juga membuat semua tabel kasir.
set -eu
export PATH="/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"   # Penjadwal Tugas DSM memakai PATH pendek
dc() { if docker compose version >/dev/null 2>&1; then docker compose "$@"; else docker-compose "$@"; fi; }
cd "$(dirname "$0")"
SYN=$(pwd); REPO=$(cd .. && pwd)
PROJ=${PROJ:-kasir-lunpia}
DB_IMAGE=supabase/postgres:17.6.1.136   # sudah terunduh untuk database, jadi tidak perlu unduhan baru

[ -f .env ] || { echo "Belum ada .env. Jalankan dulu: sh siapkan.sh https://alamat-kasir"; exit 1; }
PW=$(sed -n 's/^POSTGRES_PASSWORD=//p' .env)

# 1. Kode terbaru (lewat docker, karena DSM tidak selalu punya git)
if [ "${1:-}" != "--tanpa-unduh" ] && [ -d "$REPO/.git" ]; then
  echo "Mengambil versi terbaru dari GitHub..."
  docker run --rm -v "$REPO":/git -w /git alpine/git:2.47.2 -c safe.directory=/git pull --ff-only
fi

# 2. config.js dibuat ulang (info toko bisa berubah), kunci lama tetap dipakai
sh ./siapkan.sh >/dev/null

# 3. Pembaruan database
docker run --rm --network "${PROJ}_default" -v "$REPO/supabase":/sql:ro \
  -e PGPASSWORD="$PW" -e PGSSLMODE=disable \
  -e DATABASE_URL="postgres://postgres:$PW@db:5432/postgres" \
  --entrypoint bash "$DB_IMAGE" -c '
    set -euo pipefail
    q() { psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -qAtX "$@"; }
    if [ "$(q -c "select to_regclass('"'"'public.products'"'"') is null")" = t ]; then
      echo "Database kosong: membuat tabel kasir (schema.sql)..."
      q -f /sql/schema.sql
    fi
    cp -r /sql /tmp/sql && cd /tmp/sql && bash pasang_pembaruan.sh'

echo "Selesai: kasir sudah versi terbaru."
