#!/bin/sh
# Cadangan seluruh database kasir (data + akun login) ke folder data/cadangan.
# Jadwalkan di DSM → Panel Kontrol → Penjadwal Tugas, tiap hari (mis. 23.30):
#   sh /volume1/docker/kasir/synology/cadangan.sh
# Menyimpan 30 cadangan terakhir. Salin folder itu ke tempat lain dengan Hyper Backup
# (mis. USB atau Google Drive) supaya aman kalau NAS rusak.
set -eu
export PATH="/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"   # Penjadwal Tugas DSM memakai PATH pendek
dc() { if docker compose version >/dev/null 2>&1; then docker compose "$@"; else docker-compose "$@"; fi; }
cd "$(dirname "$0")"
PROJ=${PROJ:-kasir-lunpia}
SIMPAN=${SIMPAN:-30}
DATA_DIR=$(sed -n 's/^DATA_DIR=//p' .env); DATA_DIR=${DATA_DIR:-./data}
mkdir -p "$DATA_DIR/cadangan"
nama="kasir-$(date +%Y-%m-%d_%H%M).dump"

# pg_dump di dalam container database (supabase_admin: ikut menyimpan akun login)
dc -p "$PROJ" exec -T db pg_dump -U supabase_admin -d postgres -Fc \
  -n public -n auth > "$DATA_DIR/cadangan/$nama.tmp"
# Cadangan yang gagal atau kosong tidak dianggap jadi
[ "$(wc -c < "$DATA_DIR/cadangan/$nama.tmp")" -gt 10000 ] || { rm -f "$DATA_DIR/cadangan/$nama.tmp"; echo "GAGAL: cadangan kosong"; exit 1; }
mv "$DATA_DIR/cadangan/$nama.tmp" "$DATA_DIR/cadangan/$nama"
chmod 600 "$DATA_DIR/cadangan/$nama"

# Hapus yang lama, simpan $SIMPAN terbaru
ls -1t "$DATA_DIR"/cadangan/kasir-*.dump 2>/dev/null | tail -n +$((SIMPAN + 1)) | while read -r f; do rm -f "$f"; done
echo "Cadangan dibuat: $DATA_DIR/cadangan/$nama ($(du -h "$DATA_DIR/cadangan/$nama" | cut -f1))"
