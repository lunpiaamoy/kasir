-- Kata sandi peran internal Supabase = POSTGRES_PASSWORD (dari .env).
-- Hanya peran yang dipakai di Synology (tanpa storage & edge functions).
\set pgpass `echo "$POSTGRES_PASSWORD"`

ALTER USER authenticator WITH PASSWORD :'pgpass';
ALTER USER pgbouncer WITH PASSWORD :'pgpass';
ALTER USER supabase_auth_admin WITH PASSWORD :'pgpass';
