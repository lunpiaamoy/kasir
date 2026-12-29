-- Tutup akses tanpa login, dan samakan hak akun staf di Supabase & Synology.
-- Database di Synology memberi hak bawaan ke semua orang (peran anon) untuk setiap tabel & fungsi,
-- sehingga isi nota bisa dibaca lewat order_json tanpa login. Di sini semua hak dicabut dulu,
-- lalu hanya yang dipakai aplikasi yang diberikan lagi, dan hanya untuk akun yang login.
-- Tabel atau fungsi BARU di pembaruan berikutnya harus diberi "grant ... to authenticated" sendiri.
-- Password staf baru minimal 10 karakter (password lama tetap berlaku). Aman dijalankan ulang.
begin;

-- ---------- Hak bawaan untuk objek yang dibuat nanti ----------
alter default privileges for role postgres in schema public revoke all on tables    from anon, authenticated;
alter default privileges for role postgres in schema public revoke all on sequences from anon, authenticated;
alter default privileges for role postgres in schema public revoke all on functions from anon, authenticated;
alter default privileges for role postgres revoke execute on functions from public;

-- ---------- Password staf ----------
create or replace function public.set_staff_password(p_email text, p_password text) returns void
language plpgsql security definer set search_path = public, extensions as $$
declare
  v_email text := lower(trim(p_email));
  v_id    uuid;
begin
  if not public.is_owner() then raise exception 'Hanya pemilik yang bisa mengatur password staf'; end if;
  if length(coalesce(p_password, '')) < 10 then raise exception 'Password minimal 10 karakter'; end if;
  if not exists (select 1 from public.staff where lower(email) = v_email) then
    raise exception 'Email ini tidak ada di daftar staf';
  end if;

  -- Akun sudah ada: ganti password
  update auth.users
     set encrypted_password = extensions.crypt(p_password, extensions.gen_salt('bf')),
         email_confirmed_at = coalesce(email_confirmed_at, now()),
         updated_at = now()
   where lower(email) = v_email
  returning id into v_id;
  if v_id is not null then return; end if;

  -- Akun belum ada: buat akun login email + password (sama seperti "Add user" dengan Auto Confirm)
  v_id := gen_random_uuid();
  insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
                          raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
                          confirmation_token, recovery_token, email_change_token_new, email_change)
  values ('00000000-0000-0000-0000-000000000000', v_id, 'authenticated', 'authenticated', v_email,
          extensions.crypt(p_password, extensions.gen_salt('bf')), now(),
          '{"provider": "email", "providers": ["email"]}'::jsonb, '{}'::jsonb, now(), now(),
          '', '', '', '');
  insert into auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
  values (gen_random_uuid(), v_id, v_id::text,
          jsonb_build_object('sub', v_id::text, 'email', v_email, 'email_verified', true),
          'email', now(), now(), now());
end $$;

-- ---------- Cabut semua, lalu beri yang perlu saja ----------
revoke all on all tables    in schema public from public, anon, authenticated;
revoke all on all sequences in schema public from public, anon, authenticated;

do $$
declare r record;
begin
  for r in
    select p.oid::regprocedure as f, p.proname
      from pg_proc p
     where p.pronamespace = 'public'::regnamespace and p.prokind = 'f'
       and not exists (select 1 from pg_depend d where d.classid = 'pg_proc'::regclass and d.objid = p.oid and d.deptype = 'e')
  loop
    execute format('revoke all on function %s from public, anon, authenticated', r.f);
    if r.proname = any (array[
      -- dipanggil aplikasi (db.js)
      'my_role','my_perms','my_options','is_staff','set_staff_perms','save_staff','delete_staff','set_staff_password','staff_logins',
      'create_order','update_order','cancel_order','delete_order','mark_done','add_payment','log_drawer',
      'add_stock','move_stock','stock_opname','delete_product','product_cost',
      'contact_orders','contact_summary','update_contact','save_production','delete_production','material_used',
      'restore_backup','heartbeat','heartbeat_end','online_devices',
      -- dipakai aturan baca/tulis tabel (policy) dan fungsi di atas
      'is_owner','can','can_see_all_orders','cash_out_allowed','contact_key','perm_defaults']) then
      execute format('grant execute on function %s to authenticated', r.f);
    end if;
  end loop;
end $$;

grant usage on schema public to authenticated;
grant select on public.staff, public.orders, public.order_items, public.order_payments, public.stock_moves,
  public.productions, public.activity_log to authenticated;
grant select, insert, update on public.products, public.app_state to authenticated;
grant select, insert, update, delete on public.cash_days, public.cash_out, public.hidden_contacts,
  public.ingredients, public.recipes to authenticated;
grant usage, select on all sequences in schema public to authenticated;

-- ---------- Periksa: gagal (tanpa mengubah apa pun) kalau masih ada yang terbuka ----------
do $$
declare v text;
begin
  select string_agg(x, ', ') into v from (
    select c.relname::text x from pg_class c
     where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'v', 'm', 'p')
       and has_table_privilege('anon', c.oid, 'select, insert, update, delete, truncate')
    union all
    select p.oid::regprocedure::text from pg_proc p
     where p.pronamespace = 'public'::regnamespace and p.prokind = 'f'
       and has_function_privilege('anon', p.oid, 'execute')
       and not exists (select 1 from pg_depend d where d.classid = 'pg_proc'::regclass and d.objid = p.oid and d.deptype = 'e')
    union all
    select 'tanpa RLS: ' || c.relname from pg_class c
     where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'p') and not c.relrowsecurity
  ) t;
  if v is not null then raise exception 'Masih terbuka tanpa login: %', v; end if;
end $$;

commit;
