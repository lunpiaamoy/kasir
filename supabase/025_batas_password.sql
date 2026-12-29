-- Batas password: kasir minimal 6 karakter, pemilik tetap minimal 10 (halaman kasir terbuka di internet).
-- Kasir yang password-nya masih pendek tidak bisa dijadikan pemilik sebelum password-nya diganti.
-- Password yang sudah ada tidak berubah. Aman dijalankan ulang.
begin;

create or replace function public.set_staff_password(p_email text, p_password text) returns void
language plpgsql security definer set search_path = public, extensions as $$
declare
  v_email text := lower(trim(p_email));
  v_id    uuid;
  v_role  text;
  v_pendek boolean := length(coalesce(p_password, '')) < 10;
begin
  if not public.is_owner() then raise exception 'Hanya pemilik yang bisa mengatur password staf'; end if;
  select role into v_role from public.staff where lower(email) = v_email;
  if not found then raise exception 'Username ini tidak ada di daftar staf'; end if;
  if v_role = 'pemilik' and v_pendek then raise exception 'Password pemilik minimal 10 karakter'; end if;
  if length(coalesce(p_password, '')) < 6 then raise exception 'Password minimal 6 karakter'; end if;

  -- Akun sudah ada: ganti password
  update auth.users
     set encrypted_password = extensions.crypt(p_password, extensions.gen_salt('bf')),
         email_confirmed_at = coalesce(email_confirmed_at, now()),
         raw_app_meta_data = coalesce(raw_app_meta_data, '{}'::jsonb) || jsonb_build_object('password_pendek', v_pendek),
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
          jsonb_build_object('provider', 'email', 'providers', jsonb_build_array('email'), 'password_pendek', v_pendek), '{}'::jsonb, now(), now(),
          '', '', '', '');
  insert into auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
  values (gen_random_uuid(), v_id, v_id::text,
          jsonb_build_object('sub', v_id::text, 'email', v_email, 'email_verified', true),
          'email', now(), now(), now());
end $$;
revoke all on function public.set_staff_password(text, text) from public, anon;
grant execute on function public.set_staff_password(text, text) to authenticated;

create or replace function public.cek_password_pemilik() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.role = 'pemilik' and exists (select 1 from auth.users u
      where lower(u.email) = lower(new.email) and u.raw_app_meta_data ->> 'password_pendek' = 'true') then
    raise exception 'Password akun ini masih pendek. Ganti dulu menjadi minimal 10 karakter, baru jadikan pemilik';
  end if;
  return new;
end $$;
revoke all on function public.cek_password_pemilik() from public, anon, authenticated;
drop trigger if exists cek_password_pemilik on public.staff;
create trigger cek_password_pemilik before insert or update of role on public.staff
  for each row execute function public.cek_password_pemilik();

commit;
