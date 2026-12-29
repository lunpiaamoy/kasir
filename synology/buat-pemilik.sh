#!/bin/sh
# Membuat (atau mengganti password) akun PEMILIK di kasir Synology.
# Hanya perlu kalau mulai dari database kosong. Kalau data dipindah dari Supabase
# dengan pindah-data.sh, akun lama ikut pindah dan skrip ini tidak perlu.
#   sh buat-pemilik.sh email@contoh.com
# Password diketik saat diminta (tidak terlihat, tidak tersimpan di riwayat).
set -eu
export PATH="/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"   # Penjadwal Tugas DSM memakai PATH pendek
dc() { if docker compose version >/dev/null 2>&1; then docker compose "$@"; else docker-compose "$@"; fi; }
cd "$(dirname "$0")"
EMAIL=$(printf '%s' "${1:-}" | tr 'A-Z' 'a-z')
case "$EMAIL" in *@*.*) ;; *) echo "Pakai: sh buat-pemilik.sh email@contoh.com"; exit 1 ;; esac

printf 'Password baru untuk %s (min. 10 karakter): ' "$EMAIL"; stty -echo 2>/dev/null || true; read -r PASS; stty echo 2>/dev/null || true; echo
[ "${#PASS}" -ge 10 ] || { echo "Password terlalu pendek."; exit 1; }

dc exec -T db psql -U supabase_admin -d postgres -v ON_ERROR_STOP=1 -q \
  -v email="$EMAIL" -v pass="$PASS" <<'SQL'
select set_config('kasir.email', :'email', false), set_config('kasir.pass', :'pass', false) \g /dev/null
do $$
declare
  v_email text := current_setting('kasir.email');
  v_pass  text := current_setting('kasir.pass');
  v_id    uuid;
begin
  insert into public.staff (email, role) values (v_email, 'pemilik')
    on conflict (email) do update set role = 'pemilik';
  update auth.users set encrypted_password = extensions.crypt(v_pass, extensions.gen_salt('bf')),
         email_confirmed_at = coalesce(email_confirmed_at, now()), updated_at = now()
   where lower(email) = v_email returning id into v_id;
  if v_id is null then
    v_id := gen_random_uuid();
    insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
                            raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
                            confirmation_token, recovery_token, email_change_token_new, email_change)
    values ('00000000-0000-0000-0000-000000000000', v_id, 'authenticated', 'authenticated', v_email,
            extensions.crypt(v_pass, extensions.gen_salt('bf')), now(),
            '{"provider": "email", "providers": ["email"]}'::jsonb, '{}'::jsonb, now(), now(), '', '', '', '');
    insert into auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
    values (gen_random_uuid(), v_id, v_id::text,
            jsonb_build_object('sub', v_id::text, 'email', v_email, 'email_verified', true), 'email', now(), now(), now());
  end if;
end $$;
SQL
echo "Akun pemilik $EMAIL siap. Silakan login di aplikasi kasir."
