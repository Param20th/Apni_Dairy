-- Apni Dairy MVP foundation. Apply through the Supabase CLI after linking a project.
create extension if not exists pgcrypto;

create table public.customers (
  id uuid primary key references auth.users(id) on delete cascade,
  phone text not null unique check (phone ~ '^\+91[6-9][0-9]{9}$'),
  name text,
  preferred_language text not null default 'hi' check (preferred_language in ('hi','en')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.addresses (
  id uuid primary key default gen_random_uuid(), customer_id uuid not null references public.customers(id) on delete cascade,
  street text not null, locality text not null, landmark text, latitude double precision, longitude double precision,
  is_default boolean not null default false, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create unique index one_default_address_per_customer on public.addresses(customer_id) where is_default;

create table public.dairies (
  id uuid primary key default gen_random_uuid(), name text not null, address text not null, locality text not null,
  latitude double precision, longitude double precision, phone text, verified boolean not null default false,
  operating_hours jsonb not null default '{}'::jsonb, image_url text, created_at timestamptz not null default now()
);

create table public.products (
  id uuid primary key default gen_random_uuid(), dairy_id uuid not null references public.dairies(id) on delete restrict,
  name_hi text not null, name_en text, image_url text, audio_text_hi text not null, category text not null,
  size numeric(10,2) not null check(size>0), unit text not null, price numeric(10,2) not null check(price>=0),
  stock_status text not null default 'available' check(stock_status in ('available','unavailable','limited')),
  active boolean not null default true, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);

create table public.routines (
  id uuid primary key default gen_random_uuid(), customer_id uuid not null references public.customers(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete restrict, quantity numeric(10,2) not null check(quantity>=0),
  morning_quantity numeric(10,2) not null default 0 check(morning_quantity>=0), evening_quantity numeric(10,2) not null default 0 check(evening_quantity>=0),
  active_days smallint[] not null default '{1,2,3,4,5,6,7}' check(active_days <@ array[1,2,3,4,5,6,7]::smallint[]),
  status text not null default 'active' check(status in ('active','paused','cancelled')), payment_plan text not null check(payment_plan in ('per_delivery','monthly','prepaid')),
  start_date date not null, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);

create table public.routine_overrides (
  id uuid primary key default gen_random_uuid(), routine_id uuid not null references public.routines(id) on delete cascade,
  date date not null, new_quantity numeric(10,2) check(new_quantity>=0), skip boolean not null default false, reason text,
  created_at timestamptz not null default now(), unique(routine_id,date), check(skip or new_quantity is not null)
);

create table public.orders (
  id uuid primary key default gen_random_uuid(), customer_id uuid not null references public.customers(id) on delete restrict,
  order_type text not null check(order_type in ('one_time','routine','mehman')), scheduled_date date not null,
  delivery_window text not null, status text not null default 'received' check(status in ('received','preparing','out_for_delivery','delivered','failed','cancelled')),
  payment_method text check(payment_method in ('upi','cash')), payment_plan text not null check(payment_plan in ('per_delivery','monthly','prepaid')),
  payment_status text not null default 'pending' check(payment_status in ('pending','paid','failed','refunded')),
  subtotal numeric(10,2) not null check(subtotal>=0), delivery_fee numeric(10,2) not null default 0 check(delivery_fee>=0),
  total numeric(10,2) generated always as (subtotal+delivery_fee) stored, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.order_items (
  id uuid primary key default gen_random_uuid(), order_id uuid not null references public.orders(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete restrict, quantity numeric(10,2) not null check(quantity>0),
  unit_price numeric(10,2) not null check(unit_price>=0), line_total numeric(10,2) generated always as (quantity*unit_price) stored
);
create table public.deliveries (
  id uuid primary key default gen_random_uuid(), order_id uuid not null unique references public.orders(id) on delete cascade,
  status text not null default 'received', delivered_at timestamptz, notes text, updated_at timestamptz not null default now()
);
create table public.monthly_accounts (
  id uuid primary key default gen_random_uuid(), customer_id uuid not null references public.customers(id) on delete cascade,
  month date not null check(date_trunc('month',month::timestamp)::date=month), total numeric(10,2) not null default 0,
  paid numeric(10,2) not null default 0, status text not null default 'open' check(status in ('open','due','paid')), unique(customer_id,month)
);
create table public.payments (
  id uuid primary key default gen_random_uuid(), customer_id uuid not null references public.customers(id) on delete restrict,
  order_id uuid references public.orders(id) on delete restrict, provider text, provider_payment_id text unique,
  amount numeric(10,2) not null check(amount>0), status text not null check(status in ('created','authorized','captured','failed','refunded')),
  created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.bulk_enquiries (
  id uuid primary key default gen_random_uuid(), customer_id uuid not null references public.customers(id) on delete cascade,
  reason text not null, requested_quantity text, contact_channel text not null check(contact_channel in ('whatsapp','phone','callback')),
  status text not null default 'new', created_at timestamptz not null default now()
);

-- Keep the application profile synchronized with Supabase Auth. The function
-- lives outside exposed schemas, has a fixed empty search_path, and is not
-- directly callable by API roles.
create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

create or replace function private.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.phone is not null then
    insert into public.customers (id, phone)
    values (new.id, new.phone)
    on conflict (id) do update
      set phone = excluded.phone,
          updated_at = now();
  end if;
  return new;
end;
$$;

revoke all on function private.handle_new_auth_user() from public, anon, authenticated;

create trigger on_auth_user_created
after insert or update of phone on auth.users
for each row execute function private.handle_new_auth_user();

alter table public.customers enable row level security; alter table public.addresses enable row level security;
alter table public.dairies enable row level security; alter table public.products enable row level security;
alter table public.routines enable row level security; alter table public.routine_overrides enable row level security;
alter table public.orders enable row level security; alter table public.order_items enable row level security;
alter table public.deliveries enable row level security; alter table public.monthly_accounts enable row level security;
alter table public.payments enable row level security; alter table public.bulk_enquiries enable row level security;

create policy customers_own_select on public.customers for select to authenticated using ((select auth.uid())=id);
create policy customers_own_insert on public.customers for insert to authenticated with check ((select auth.uid())=id);
create policy customers_own_update on public.customers for update to authenticated using ((select auth.uid())=id) with check ((select auth.uid())=id);
create policy addresses_own_all on public.addresses for all to authenticated using ((select auth.uid())=customer_id) with check ((select auth.uid())=customer_id);
create policy verified_dairies_read on public.dairies for select to authenticated using (verified);
create policy active_products_read on public.products for select to authenticated using (active);
create policy routines_own_all on public.routines for all to authenticated using ((select auth.uid())=customer_id) with check ((select auth.uid())=customer_id);
create policy overrides_own_all on public.routine_overrides for all to authenticated using (exists(select 1 from public.routines r where r.id=routine_id and r.customer_id=(select auth.uid()))) with check (exists(select 1 from public.routines r where r.id=routine_id and r.customer_id=(select auth.uid())));
create policy orders_own_select on public.orders for select to authenticated using ((select auth.uid())=customer_id);
create policy orders_own_insert on public.orders for insert to authenticated with check ((select auth.uid())=customer_id);
create policy order_items_own_select on public.order_items for select to authenticated using (exists(select 1 from public.orders o where o.id=order_id and o.customer_id=(select auth.uid())));
create policy order_items_own_insert on public.order_items for insert to authenticated with check (exists(select 1 from public.orders o where o.id=order_id and o.customer_id=(select auth.uid())));
create policy deliveries_own_select on public.deliveries for select to authenticated using (exists(select 1 from public.orders o where o.id=order_id and o.customer_id=(select auth.uid())));
create policy accounts_own_select on public.monthly_accounts for select to authenticated using ((select auth.uid())=customer_id);
create policy payments_own_select on public.payments for select to authenticated using ((select auth.uid())=customer_id);
create policy bulk_own_all on public.bulk_enquiries for all to authenticated using ((select auth.uid())=customer_id) with check ((select auth.uid())=customer_id);

create index routines_customer_idx on public.routines(customer_id); create index orders_customer_date_idx on public.orders(customer_id,scheduled_date desc);
create index products_dairy_active_idx on public.products(dairy_id,active); create index overrides_routine_date_idx on public.routine_overrides(routine_id,date);
create index routines_product_idx on public.routines(product_id);
create index order_items_order_idx on public.order_items(order_id);
create index order_items_product_idx on public.order_items(product_id);
create index payments_customer_idx on public.payments(customer_id);
create index payments_order_idx on public.payments(order_id) where order_id is not null;
create index bulk_enquiries_customer_idx on public.bulk_enquiries(customer_id);

-- Explicit Data API privileges (RLS still decides which rows are accessible).
grant usage on schema public to authenticated;
grant select, insert, update on public.customers to authenticated;
grant select, insert, update, delete on public.addresses, public.routines, public.routine_overrides, public.bulk_enquiries to authenticated;
grant select on public.dairies, public.products, public.deliveries, public.monthly_accounts, public.payments to authenticated;
grant select, insert on public.orders, public.order_items to authenticated;
