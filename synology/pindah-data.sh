#!/bin/sh
# Memindahkan SEMUA data kasir dari Supabase (online) ke Synology, sekali saja:
# produk, nota, pembayaran, stok, kas, kontak, produksi, staf & wewenang, catatan aktivitas,
# dan akun login staf (password tetap sama).
#   sh pindah-data.sh
# Alamat database Supabase (Supabase → Connect → Session pooler, dengan password database)
# ditanyakan saat dijalankan, atau dibaca dari berkas sumber.txt di folder ini yang langsung
# dihapus setelah dibaca (untuk dijalankan dari Penjadwal Tugas DSM). Alamat itu tidak disimpan.
# Data di Supabase tidak diubah atau dihapus.
#
# Kalau di Synology sudah ada data (mis. sudah mencoba dari kosong), jalankan:
#   sh pindah-data.sh --kosongkan
# untuk menghapus data uji di Synology dulu sebelum memindah.
set -eu
export PATH="/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"   # Penjadwal Tugas DSM memakai PATH pendek
dc() { if docker compose version >/dev/null 2>&1; then docker compose "$@"; else docker-compose "$@"; fi; }
cd "$(dirname "$0")"
PROJ=${PROJ:-kasir-lunpia}
DB_IMAGE=supabase/postgres:17.6.1.136
[ -f .env ] || { echo "Belum ada .env. Jalankan dulu: sh siapkan.sh https://alamat-kasir"; exit 1; }
PW=$(sed -n 's/^POSTGRES_PASSWORD=//p' .env)
KOSONGKAN=0; [ "${1:-}" = "--kosongkan" ] && KOSONGKAN=1

if [ -z "${SUMBER:-}" ] && [ -f sumber.txt ]; then
  SUMBER=$(head -n 1 sumber.txt | tr -d '\r\n '); rm -f sumber.txt   # dibaca sekali lalu dihapus
fi
if [ -z "${SUMBER:-}" ]; then
  echo "Tempel alamat database Supabase (Session pooler, password sudah diisi), lalu Enter."
  printf 'Alamat (tidak terlihat): '; stty -echo 2>/dev/null || true; read -r SUMBER; stty echo 2>/dev/null || true; echo
fi
case "$SUMBER" in postgres://*|postgresql://*) ;; *) echo "Alamat harus diawali postgresql://"; exit 1 ;; esac

KERJA=$(mktemp -d); trap 'rm -rf "$KERJA"' EXIT; chmod 700 "$KERJA"

docker run --rm -i --network "${PROJ}_default" -v "$KERJA":/kerja \
  -e SUMBER="$SUMBER" -e TUJUAN="postgres://supabase_admin:$PW@db:5432/postgres" -e KOSONGKAN="$KOSONGKAN" \
  -e SSL_SUMBER="${SSL_SUMBER:-require}" --entrypoint bash "$DB_IMAGE" -s <<'SKRIP'
set -euo pipefail
src() { PGSSLMODE=$SSL_SUMBER psql "$SUMBER" -v ON_ERROR_STOP=1 -qAtX "$@"; }
dst() { PGSSLMODE=disable psql "$TUJUAN" -v ON_ERROR_STOP=1 -qAtX "$@"; }
cd /kerja

echo "1/5 Memeriksa kedua database..."
src -c "select 1" >/dev/null
ada=$(dst -c "select count(*) from pg_tables where schemaname = 'public'")
if [ "$ada" != 0 ]; then
  if [ "$KOSONGKAN" != 1 ]; then
    echo "Database Synology sudah berisi $ada tabel. Jalankan dengan --kosongkan untuk menghapusnya dulu."; exit 1
  fi
  echo "   Mengosongkan data di Synology..."
  dst -c "drop schema public cascade; create schema public authorization pg_database_owner;
          grant usage on schema public to postgres, anon, authenticated, service_role;
          grant all on schema public to postgres;
          delete from auth.identities; delete from auth.users;"
fi

echo "2/5 Mengambil data dari Supabase..."
PGSSLMODE=$SSL_SUMBER pg_dump "$SUMBER" -n public -Fc -f public.dump
src -c "\copy (select id, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at, last_sign_in_at from auth.users) to 'users.csv' csv"
src -c "\copy (select id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at from auth.identities) to 'identities.csv' csv"
src -c "select tablename from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public'" > realtime.txt

echo "3/5 Memasang tabel & data di Synology..."
# Skema public sudah ada di Synology; komentar & pembuatan skemanya dilewati
pg_restore -l public.dump | grep -v -E ' SCHEMA - public | COMMENT - SCHEMA public ' > daftar.txt
# Tanpa ini, tabel & fungsi yang dipasang otomatis terbuka untuk orang yang belum login
dst -c "alter default privileges in schema public revoke all on tables from anon, authenticated;
        alter default privileges in schema public revoke all on sequences from anon, authenticated;
        alter default privileges in schema public revoke all on functions from anon, authenticated;"
PGSSLMODE=disable pg_restore -d "$TUJUAN" -L daftar.txt --disable-triggers --exit-on-error public.dump

echo "4/5 Memindah akun login staf..."
dst <<'SQL'
create temp table u (id uuid, email text, encrypted_password text, email_confirmed_at timestamptz,
  raw_app_meta_data jsonb, raw_user_meta_data jsonb, created_at timestamptz, updated_at timestamptz, last_sign_in_at timestamptz);
create temp table i (id uuid, user_id uuid, provider_id text, identity_data jsonb, provider text,
  last_sign_in_at timestamptz, created_at timestamptz, updated_at timestamptz);
\copy u from 'users.csv' csv
\copy i from 'identities.csv' csv
insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data,
                        raw_user_meta_data, created_at, updated_at, last_sign_in_at,
                        confirmation_token, recovery_token, email_change_token_new, email_change)
select '00000000-0000-0000-0000-000000000000', id, 'authenticated', 'authenticated', email, encrypted_password,
       email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at, last_sign_in_at, '', '', '', ''
  from u on conflict (id) do nothing;
insert into auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
select id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at
  from i where exists (select 1 from auth.users x where x.id = i.user_id) on conflict do nothing;
SQL

echo "5/5 Menyalakan sinkron antar perangkat & memeriksa jumlah data..."
while read -r t; do
  [ -n "$t" ] || continue
  dst -c "do \$\$ begin alter publication supabase_realtime add table public.\"$t\"; exception when duplicate_object then null; end \$\$;"
done < realtime.txt
dst -c "notify pgrst, 'reload schema'"

beda=0
for t in $(src -c "select tablename from pg_tables where schemaname = 'public' order by 1"); do
  a=$(src -c "select count(*) from public.\"$t\""); b=$(dst -c "select count(*) from public.\"$t\"")
  if [ "$a" = "$b" ]; then printf '   %-20s %8s  cocok\n' "$t" "$b"; else printf '   %-20s %8s → %s  TIDAK COCOK\n' "$t" "$a" "$b"; beda=1; fi
done
a=$(src -c "select count(*) from auth.users"); b=$(dst -c "select count(*) from auth.users")
printf '   %-20s %8s → %s\n' "akun login" "$a" "$b"
[ "$beda" = 0 ] && [ "$a" = "$b" ] || { echo "Ada jumlah yang tidak cocok. Jangan pakai Synology dulu; kirim hasil ini."; exit 1; }
echo "Semua data cocok."
SKRIP
echo "Selesai. Lanjut (WAJIB, menutup akses tanpa login): sh perbarui.sh, lalu buka kasir di alamat Synology dan login seperti biasa."
