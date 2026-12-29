#!/bin/sh
# Memulihkan kasir dari cadangan buatan cadangan.sh (mis. setelah NAS diganti atau data rusak).
#   sh pulihkan.sh data/cadangan/kasir-2026-12-28_2330.dump
# PERHATIAN: semua data kasir yang ada di Synology sekarang DIGANTI isi cadangan.
set -eu
export PATH="/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"   # Penjadwal Tugas DSM memakai PATH pendek
dc() { if docker compose version >/dev/null 2>&1; then docker compose "$@"; else docker-compose "$@"; fi; }
cd "$(dirname "$0")"
PROJ=${PROJ:-kasir-lunpia}
DB_IMAGE=supabase/postgres:17.6.1.136
F="${1:-}"
[ -f "$F" ] || { echo "Pakai: sh pulihkan.sh data/cadangan/kasir-....dump"; exit 1; }
PW=$(sed -n 's/^POSTGRES_PASSWORD=//p' .env)
if [ "${YAKIN:-}" != "ya" ]; then
  printf 'Semua data kasir di Synology akan diganti isi %s. Ketik ya untuk lanjut: ' "$(basename "$F")"
  read -r jawab; [ "$jawab" = "ya" ] || { echo "Dibatalkan."; exit 1; }
fi

DIR=$(cd "$(dirname "$F")" && pwd)
HASIL=$(docker run --rm -i --network "${PROJ}_default" -v "$DIR":/c:ro -v "$(cd .. && pwd)/supabase":/sql:ro -e F="/c/$(basename "$F")" \
  -e TUJUAN="postgres://supabase_admin:$PW@db:5432/postgres" -e PGSSLMODE=disable \
  --entrypoint bash "$DB_IMAGE" -s <<'SKRIP'
set -euo pipefail
dst() { psql "$TUJUAN" -v ON_ERROR_STOP=1 -qAtX "$@"; }
echo "1/3 Mengosongkan data lama..."
dst -c "drop schema if exists public cascade; create schema public authorization pg_database_owner;
        grant usage on schema public to postgres, anon, authenticated, service_role;
        grant all on schema public to postgres;
        delete from auth.identities; delete from auth.users;"
echo "2/3 Memasang tabel & data kasir..."
pg_restore -l "$F" | grep -E '^[0-9]+; [0-9]+ [0-9]+ ' | grep ' public ' \
  | grep -v -E ' SCHEMA - public | COMMENT - SCHEMA public ' > /tmp/daftar.txt
dst -c "alter default privileges in schema public revoke all on tables from anon, authenticated;
        alter default privileges in schema public revoke all on sequences from anon, authenticated;
        alter default privileges in schema public revoke all on functions from anon, authenticated;"
pg_restore -d "$TUJUAN" -L /tmp/daftar.txt --disable-triggers --exit-on-error "$F"
echo "3/3 Memasang akun login..."
pg_restore -d "$TUJUAN" --data-only --disable-triggers -n auth -t users -t identities "$F"
dst -c "do \$\$ declare t text; begin
          foreach t in array array['orders','products','cash_days','cash_out','productions','order_payments'] loop
            if to_regclass('public.' || t) is not null then
              begin execute format('alter publication supabase_realtime add table public.%I', t);
              exception when duplicate_object then null; end;
            end if;
          end loop; end \$\$;
        notify pgrst, 'reload schema';"
# Cadangan lama bisa membawa hak akses yang terlalu longgar
dst -f /sql/024_tutup_akses_tanpa_login.sql
echo "   Nota: $(dst -c 'select count(*) from public.orders') · Produk: $(dst -c 'select count(*) from public.products') · Akun: $(dst -c 'select count(*) from auth.users')"
echo PULIH-OK
SKRIP
)
printf '%s\n' "$HASIL" | grep -v PULIH-OK
case "$HASIL" in *PULIH-OK*) echo "Selesai dipulihkan. Buka kasir dan periksa data terakhir." ;; *) echo "GAGAL memulihkan."; exit 1 ;; esac
