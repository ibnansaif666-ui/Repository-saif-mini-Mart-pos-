-- Saif Mini Mart POS schema. Run once in Supabase SQL Editor.
create extension if not exists pgcrypto;

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null,
  barcode text,
  category text not null default 'General',
  cost_price numeric(12,2) not null default 0 check (cost_price >= 0),
  sale_price numeric(12,2) not null default 0 check (sale_price >= 0),
  stock_qty integer not null default 0 check (stock_qty >= 0),
  created_at timestamptz not null default now(),
  unique(user_id, barcode)
);
create table if not exists public.sales (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  customer_name text,
  payment_method text not null default 'cash',
  total_amount numeric(12,2) not null default 0,
  gross_profit numeric(12,2) not null default 0,
  created_at timestamptz not null default now()
);
create table if not exists public.sale_items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  sale_id uuid not null references public.sales(id) on delete cascade,
  product_id uuid not null references public.products(id),
  product_name text not null,
  quantity integer not null check (quantity > 0),
  unit_price numeric(12,2) not null,
  unit_cost numeric(12,2) not null,
  line_total numeric(12,2) not null
);
create table if not exists public.expenses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  description text not null,
  amount numeric(12,2) not null check (amount > 0),
  created_at timestamptz not null default now()
);
create table if not exists public.customers (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null, phone text, address text, created_at timestamptz not null default now()
);
create table if not exists public.suppliers (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null, phone text, address text, created_at timestamptz not null default now()
);
create table if not exists public.stock_movements (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  product_id uuid not null references public.products(id),
  movement_type text not null check (movement_type in ('sale','purchase','adjustment')),
  quantity integer not null,
  note text,
  created_at timestamptz not null default now()
);

alter table public.products enable row level security;
alter table public.sales enable row level security;
alter table public.sale_items enable row level security;
alter table public.expenses enable row level security;
alter table public.customers enable row level security;
alter table public.suppliers enable row level security;
alter table public.stock_movements enable row level security;

do $$ declare tbl text; begin
 foreach tbl in array array['products','sales','sale_items','expenses','customers','suppliers','stock_movements'] loop
  execute format('drop policy if exists "owner access" on public.%I',tbl);
  execute format('create policy "owner access" on public.%I for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid())',tbl);
 end loop;
end $$;

create or replace function public.complete_sale(
 p_items jsonb,
 p_customer_name text default null,
 p_payment_method text default 'cash'
) returns uuid
language plpgsql
security invoker
set search_path = public
as $$
declare
 v_sale_id uuid;
 v_item jsonb;
 v_product public.products%rowtype;
 v_qty integer;
 v_total numeric(12,2) := 0;
 v_profit numeric(12,2) := 0;
 v_price numeric(12,2);
begin
 if auth.uid() is null then raise exception 'Please sign in first'; end if;
 if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then raise exception 'Cart is empty'; end if;
 insert into public.sales(user_id,customer_name,payment_method,total_amount,gross_profit)
 values(auth.uid(),p_customer_name,p_payment_method,0,0) returning id into v_sale_id;
 for v_item in select * from jsonb_array_elements(p_items) loop
  v_qty := (v_item->>'quantity')::integer;
  if v_qty <= 0 then raise exception 'Invalid quantity'; end if;
  select * into v_product from public.products
   where id = (v_item->>'product_id')::uuid and user_id = auth.uid()
   for update;
  if not found then raise exception 'Product not found'; end if;
  if v_product.stock_qty < v_qty then raise exception 'Insufficient stock for %',v_product.name; end if;
  v_price := coalesce((v_item->>'unit_price')::numeric,v_product.sale_price);
  if v_price < 0 then raise exception 'Invalid price'; end if;
  update public.products set stock_qty = stock_qty - v_qty where id = v_product.id;
  insert into public.sale_items(user_id,sale_id,product_id,product_name,quantity,unit_price,unit_cost,line_total)
  values(auth.uid(),v_sale_id,v_product.id,v_product.name,v_qty,v_price,v_product.cost_price,v_qty*v_price);
  insert into public.stock_movements(user_id,product_id,movement_type,quantity,note)
  values(auth.uid(),v_product.id,'sale',-v_qty,'Sale '||v_sale_id::text);
  v_total := v_total + v_qty*v_price;
  v_profit := v_profit + v_qty*(v_price-v_product.cost_price);
 end loop;
 update public.sales set total_amount=v_total,gross_profit=v_profit where id=v_sale_id;
 return v_sale_id;
end $$;
grant execute on function public.complete_sale(jsonb,text,text) to authenticated;
