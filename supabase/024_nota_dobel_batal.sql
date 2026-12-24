-- Nota dobel, batal nota langsung, dan izin fungsi internal. Aman dijalankan ulang.
--  1. orders.request_key: kunci sekali pakai dari aplikasi. Kalau internet putus saat menyimpan lalu
--     kasir menekan Simpan lagi, nota yang sudah tersimpan dikembalikan, bukan dibuat dua kali.
--  2. Nota yang sudah selesai (jual langsung) bisa dibatalkan dari tab Pesanan. Kasir hanya untuk nota
--     hari ini (waktu Jakarta); nota hari sebelumnya hanya pemilik.
--  3. order_json hanya dipakai di dalam fungsi database, tidak bisa dipanggil dari luar.
begin;

alter table public.orders add column if not exists request_key text;
create unique index if not exists orders_request_key_idx on public.orders (request_key) where request_key is not null;

-- ---------- Nota baru (sama dengan 018, ditambah request_key) ----------
create or replace function public.create_order(p jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  o      public.orders;
  it     jsonb;
  prod   public.products;
  v_qty  integer;
  v_total integer := 0;
  v_year integer := extract(year from (now() at time zone 'Asia/Jakarta'))::int;
  v_seq  integer;
  v_ful  text := coalesce(nullif(p ->> 'fulfillment', ''), 'langsung');
  pp     record;
  v_key  text := nullif(left(coalesce(p ->> 'request_key', ''), 100), '');
begin
  if not public.is_staff() then raise exception 'Akun ini belum terdaftar sebagai staf'; end if;

  -- Kiriman ulang dari keranjang yang sama: kembalikan nota yang sudah tersimpan. Kunci dipegang sampai
  -- transaksi selesai, jadi dua kiriman yang datang bersamaan pun hanya menghasilkan satu nota.
  if v_key is not null then
    perform pg_advisory_xact_lock(hashtextextended(v_key, 0));
    select * into o from public.orders where request_key = v_key;
    if found then return public.order_json(o.id) || jsonb_build_object('sudah_ada', true); end if;
  end if;

  if jsonb_array_length(coalesce(p -> 'items', '[]'::jsonb)) = 0 then raise exception 'Keranjang masih kosong'; end if;

  for it in select * from jsonb_array_elements(p -> 'items') loop
    v_qty := (it ->> 'qty')::int;
    if v_qty is null or v_qty <= 0 then raise exception 'Jumlah barang tidak valid'; end if;
    select * into prod from public.products where id = (it ->> 'product_id')::bigint for update;
    if not found then raise exception 'Produk tidak ditemukan'; end if;
    v_total := v_total + prod.price * v_qty;
  end loop;

  select * into pp from public.prepare_payments(p, v_total, v_ful = 'langsung');

  insert into public.nota_counters (year, last) values (v_year, 1)
    on conflict (year) do update set last = public.nota_counters.last + 1
    returning last into v_seq;

  insert into public.orders (year, seq, customer_name, customer_wa, fulfillment, fulfill_date, fulfill_time,
                             ongkir, total, pay_method, paid, change, status, note, cashier, address, packing, request_key)
  values (v_year, v_seq,
          coalesce(p ->> 'customer_name', ''), coalesce(p ->> 'customer_wa', ''),
          v_ful, nullif(p ->> 'fulfill_date', '')::date, nullif(p ->> 'fulfill_time', '')::time,
          case when v_ful = 'kirim' then coalesce((p ->> 'ongkir')::int, 0) else 0 end,
          v_total, pp.method, pp.paid, pp.change,
          case when v_ful = 'langsung' then 'selesai' else 'menunggu' end,
          coalesce(p ->> 'note', ''), auth.jwt() ->> 'email',
          case when v_ful = 'kirim' then coalesce(p ->> 'address', '') else '' end,
          public.clean_packing(p -> 'packing'), v_key)
  returning * into o;

  for it in select * from jsonb_array_elements(p -> 'items') loop
    v_qty := (it ->> 'qty')::int;
    select * into prod from public.products where id = (it ->> 'product_id')::bigint;
    insert into public.order_items (order_id, product_id, category, name, qty, price, subtotal)
    values (o.id, prod.id, prod.category, prod.name, v_qty, prod.price, prod.price * v_qty);
    update public.products set stock = stock - v_qty where id = prod.id;
  end loop;

  insert into public.order_payments (order_id, at, method, amount)
  select o.id, o.created_at, x ->> 'method', (x ->> 'amount')::int from jsonb_array_elements(pp.pays) x;

  return public.order_json(o.id);
end $$;

-- ---------- Batal (sama dengan 011, ditambah batas hari untuk kasir) ----------
create or replace function public.cancel_order(p_id bigint, p_reason text default '') returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.can('batal') then raise exception 'Akun ini tidak punya wewenang membatalkan pesanan'; end if;
  if coalesce(trim(p_reason), '') = '' and (public.my_options() ->> 'cancel_reason_required')::boolean then
    raise exception 'Isi alasan pembatalan';
  end if;
  if not public.is_owner() and exists (select 1 from public.orders where id = p_id and status = 'selesai'
       and (created_at at time zone 'Asia/Jakarta')::date <> (now() at time zone 'Asia/Jakarta')::date) then
    raise exception 'Nota hari sebelumnya yang sudah selesai hanya bisa dibatalkan pemilik';
  end if;
  if exists (select 1 from public.orders where id = p_id and status <> 'batal' for update) then
    update public.products pr set stock = pr.stock + i.qty
      from public.order_items i where i.order_id = p_id and i.product_id = pr.id;
    update public.orders set status = 'batal', cancelled_at = now(), cancel_reason = coalesce(trim(p_reason), '')
     where id = p_id;
  end if;
end $$;

revoke execute on function public.order_json(bigint) from public, anon, authenticated;

commit;
