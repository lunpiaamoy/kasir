#!/bin/sh
# Persiapan sekali di Synology: membuat .env berisi kunci rahasia acak dan
# data/config.js (alamat database untuk aplikasi). Jalankan dari folder ini:
#   sh siapkan.sh https://kasir.namaanda.synology.me
# Aman dijalankan ulang: .env yang sudah ada tidak ditimpa (kunci lama tetap dipakai),
# hanya config.js yang dibuat ulang (mis. setelah alamat atau info toko berubah).
set -eu
export PATH="/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"   # Penjadwal Tugas DSM memakai PATH pendek
dc() { if docker compose version >/dev/null 2>&1; then docker compose "$@"; else docker-compose "$@"; fi; }
cd "$(dirname "$0")"

URL="${1:-}"
if [ -z "$URL" ] && [ -f .env ]; then URL=$(sed -n 's/^PUBLIC_URL=//p' .env); fi
case "$URL" in
  https://*) ;;
  *) echo "Pakai: sh siapkan.sh https://alamat-kasir-anda (harus https)"; exit 1 ;;
esac
URL="${URL%/}"

b64url() { openssl base64 -A | tr '+/' '-_' | tr -d '='; }
acak() { openssl rand -hex "$1"; }
jwt() {   # jwt <role> <secret>: kunci API Supabase (HS256), berlaku 10 tahun
  now=$(date +%s); exp=$((now + 315360000))
  h=$(printf '{"alg":"HS256","typ":"JWT"}' | b64url)
  p=$(printf '{"role":"%s","iss":"supabase","iat":%s,"exp":%s}' "$1" "$now" "$exp" | b64url)
  s=$(printf '%s.%s' "$h" "$p" | openssl dgst -sha256 -hmac "$2" -binary | b64url)
  printf '%s.%s.%s' "$h" "$p" "$s"
}

if [ ! -f .env ]; then
  old_umask=$(umask); umask 077
  JWT_SECRET=$(acak 32)
  cat > .env <<EOF
# Dibuat siapkan.sh $(date +%Y-%m-%d). RAHASIA: jangan dibagikan, jangan diunggah.
PUBLIC_URL=$URL
WEB_PORT=8150
DATA_DIR=./data
POSTGRES_PASSWORD=$(acak 24)
JWT_SECRET=$JWT_SECRET
JWT_EXPIRY=3600
ANON_KEY=$(jwt anon "$JWT_SECRET")
SERVICE_ROLE_KEY=$(jwt service_role "$JWT_SECRET")
SECRET_KEY_BASE=$(acak 32)
REALTIME_DB_ENC_KEY=$(acak 8)
EOF
  umask "$old_umask"
  echo "Dibuat: .env (kunci rahasia baru)"
else
  sed -i "s|^PUBLIC_URL=.*|PUBLIC_URL=$URL|" .env
  echo "Dipakai: .env yang sudah ada"
fi

ANON_KEY=$(sed -n 's/^ANON_KEY=//p' .env)
DATA_DIR=$(sed -n 's/^DATA_DIR=//p' .env); DATA_DIR=${DATA_DIR:-./data}
mkdir -p "$DATA_DIR/db" "$DATA_DIR/cadangan"

# config.js versi Synology: info toko diambil dari config.js di repo, alamat database diganti
sed -e "s|SUPABASE_URL: *'[^']*'|SUPABASE_URL: location.origin|" \
    -e "s|SUPABASE_ANON_KEY: *'[^']*'|SUPABASE_ANON_KEY: '$ANON_KEY'|" \
    ../config.js > "$DATA_DIR/config.js"
grep -q "location.origin" "$DATA_DIR/config.js" || { echo "Gagal membuat config.js"; exit 1; }
chmod 644 "$DATA_DIR/config.js"   # dibaca web server (isinya bukan rahasia: kunci publik)
echo "Dibuat: $DATA_DIR/config.js"
echo "Selesai. Lanjut: jalankan proyek di Container Manager (atau: docker compose up -d)."
