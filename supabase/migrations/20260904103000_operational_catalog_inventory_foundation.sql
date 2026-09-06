-- Operational foundation for the Apni Dukaan admin catalog and inventory.
-- This migration intentionally creates no business/demo data.

create table public.admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade,
  role text not null check (
    role in ('super_admin', 'operations', 'inventory_manager', 'delivery_manager', 'customer_support')
  ),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.admin_activity_logs (
  id bigint generated always as identity primary key,
  admin_user_id uuid not null references public.admin_users(user_id) on delete restrict,
  action text not null check (length(trim(action)) > 0),
  entity_type text not null check (length(trim(entity_type)) > 0),
  entity_id text,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create or replace function private.has_admin_role(required_roles text[] default null)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select (select auth.uid()) is not null and exists (
    select 1
    from public.admin_users
    where user_id = (select auth.uid())
      and active
      and (required_roles is null or role = any(required_roles))
  );
$$;

revoke all on function private.has_admin_role(text[]) from public, anon, authenticated;
grant usage on schema private to authenticated;
grant execute on function private.has_admin_role(text[]) to authenticated;

create table public.categories (
  id uuid primary key default gen_random_uuid(),
  parent_id uuid references public.categories(id) on delete set null,
  name_hi text not null check (length(trim(name_hi)) > 0),
  name_en text not null check (length(trim(name_en)) > 0),
  name_pa text,
  name_ur text,
  image_url text,
  sort_position integer not null default 0,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.products
  add column category_id uuid references public.categories(id) on delete restrict,
  add column name_pa text,
  add column name_ur text,
  add column short_description_hi text,
  add column short_description_en text,
  add column description_hi text,
  add column description_en text,
  add column brand text,
  add column mrp numeric(10,2),
  add column source_cost numeric(10,2),
  add column featured boolean not null default false,
  add column freshness_info text,
  add column dietary_info text,
  add column tags text[] not null default '{}',
  add column sort_position integer not null default 0;

alter table public.products
  add constraint products_mrp_nonnegative check (mrp is null or mrp >= 0),
  add constraint products_source_cost_nonnegative check (source_cost is null or source_cost >= 0),
  add constraint products_price_not_above_mrp check (mrp is null or price <= mrp);

create table public.product_images (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.products(id) on delete cascade,
  storage_path text not null unique,
  alt_text_hi text,
  alt_text_en text,
  sort_position integer not null default 0,
  is_primary boolean not null default false,
  created_at timestamptz not null default now()
);

create unique index product_images_one_primary_idx
  on public.product_images(product_id)
  where is_primary;

create table public.product_variants (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.products(id) on delete cascade,
  sku text unique,
  unit text not null check (length(trim(unit)) > 0),
  pack_size numeric(10,2) not null check (pack_size > 0),
  mrp numeric(10,2) not null check (mrp >= 0),
  selling_price numeric(10,2) not null check (selling_price >= 0 and selling_price <= mrp),
  source_cost numeric(10,2) check (source_cost is null or source_cost >= 0),
  active boolean not null default true,
  sort_position integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(product_id, unit, pack_size)
);

create table public.inventory (
  variant_id uuid primary key references public.product_variants(id) on delete cascade,
  quantity numeric(12,3) not null default 0 check (quantity >= 0),
  low_stock_threshold numeric(12,3) not null default 0 check (low_stock_threshold >= 0),
  availability text not null default 'available' check (
    availability in ('available', 'low_stock', 'temporarily_unavailable', 'unavailable')
  ),
  updated_at timestamptz not null default now()
);

create table public.suppliers (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(trim(name)) > 0),
  contact_name text,
  phone text,
  email text,
  address text,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.product_sources (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null unique references public.products(id) on delete cascade,
  supplier_id uuid references public.suppliers(id) on delete set null,
  source_name text not null check (length(trim(source_name)) > 0),
  source_location text,
  packing_information text,
  quality_check_message text,
  source_recorded_at timestamptz,
  image_path text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.stock_movements (
  id bigint generated always as identity primary key,
  variant_id uuid not null references public.product_variants(id) on delete restrict,
  quantity_change numeric(12,3) not null check (quantity_change <> 0),
  quantity_after numeric(12,3) not null check (quantity_after >= 0),
  reason text not null check (
    reason in ('supplier_receipt', 'customer_order', 'return_restock', 'damaged', 'manual_correction')
  ),
  note text,
  admin_user_id uuid not null references public.admin_users(user_id) on delete restrict,
  created_at timestamptz not null default now()
);

create or replace function private.adjust_inventory(
  p_variant_id uuid,
  p_quantity_change numeric,
  p_reason text,
  p_note text default null
)
returns public.inventory
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_admin uuid := (select auth.uid());
  updated_inventory public.inventory;
begin
  if current_admin is null or not private.has_admin_role(array['super_admin', 'operations', 'inventory_manager']) then
    raise exception 'not authorized' using errcode = '42501';
  end if;
  if p_quantity_change = 0 then
    raise exception 'quantity change must not be zero' using errcode = '22023';
  end if;
  if p_reason not in ('supplier_receipt', 'customer_order', 'return_restock', 'damaged', 'manual_correction') then
    raise exception 'invalid stock movement reason' using errcode = '22023';
  end if;

  insert into public.inventory (variant_id)
  values (p_variant_id)
  on conflict (variant_id) do nothing;

  update public.inventory
  set quantity = quantity + p_quantity_change,
      availability = case
        when quantity + p_quantity_change = 0 then 'unavailable'
        when quantity + p_quantity_change <= low_stock_threshold then 'low_stock'
        else 'available'
      end,
      updated_at = now()
  where variant_id = p_variant_id
    and quantity + p_quantity_change >= 0
  returning * into updated_inventory;

  if updated_inventory.variant_id is null then
    raise exception 'insufficient inventory' using errcode = '22003';
  end if;

  insert into public.stock_movements (
    variant_id, quantity_change, quantity_after, reason, note, admin_user_id
  ) values (
    p_variant_id, p_quantity_change, updated_inventory.quantity, p_reason, p_note, current_admin
  );

  insert into public.admin_activity_logs (
    admin_user_id, action, entity_type, entity_id, details
  ) values (
    current_admin,
    'inventory.adjusted',
    'product_variant',
    p_variant_id::text,
    jsonb_build_object(
      'quantity_change', p_quantity_change,
      'quantity_after', updated_inventory.quantity,
      'reason', p_reason
    )
  );

  return updated_inventory;
end;
$$;

revoke all on function private.adjust_inventory(uuid, numeric, text, text)
  from public, anon, authenticated;
grant execute on function private.adjust_inventory(uuid, numeric, text, text)
  to authenticated;

alter table public.admin_users enable row level security;
alter table public.admin_activity_logs enable row level security;
alter table public.categories enable row level security;
alter table public.product_images enable row level security;
alter table public.product_variants enable row level security;
alter table public.inventory enable row level security;
alter table public.suppliers enable row level security;
alter table public.product_sources enable row level security;
alter table public.stock_movements enable row level security;

create policy admin_users_self_read on public.admin_users
  for select to authenticated
  using (user_id = (select auth.uid()) or (select private.has_admin_role(array['super_admin'])));
create policy admin_users_super_admin_all on public.admin_users
  for all to authenticated
  using ((select private.has_admin_role(array['super_admin'])))
  with check ((select private.has_admin_role(array['super_admin'])));
create policy admin_activity_authorized_read on public.admin_activity_logs
  for select to authenticated
  using ((select private.has_admin_role(array['super_admin', 'operations'])));

create policy categories_customer_read on public.categories
  for select to anon, authenticated using (active);
create policy categories_admin_all on public.categories
  for all to authenticated
  using ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])))
  with check ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])));
create policy products_anon_active_read on public.products
  for select to anon using (active);
create policy products_admin_all on public.products
  for all to authenticated
  using ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])))
  with check ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])));
create policy product_images_customer_read on public.product_images
  for select to anon, authenticated
  using (exists (select 1 from public.products p where p.id = product_id and p.active));
create policy product_images_admin_all on public.product_images
  for all to authenticated
  using ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])))
  with check ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])));
create policy product_variants_customer_read on public.product_variants
  for select to anon, authenticated
  using (active and exists (select 1 from public.products p where p.id = product_id and p.active));
create policy product_variants_admin_all on public.product_variants
  for all to authenticated
  using ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])))
  with check ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])));
create policy inventory_customer_read on public.inventory
  for select to anon, authenticated
  using (exists (
    select 1 from public.product_variants v
    join public.products p on p.id = v.product_id
    where v.id = variant_id and v.active and p.active
  ));
create policy inventory_admin_read on public.inventory
  for select to authenticated
  using ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])));
create policy suppliers_admin_all on public.suppliers
  for all to authenticated
  using ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])))
  with check ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])));
create policy product_sources_customer_read on public.product_sources
  for select to anon, authenticated
  using (exists (select 1 from public.products p where p.id = product_id and p.active));
create policy product_sources_admin_all on public.product_sources
  for all to authenticated
  using ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])))
  with check ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])));
create policy stock_movements_admin_read on public.stock_movements
  for select to authenticated
  using ((select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager'])));

grant select on public.categories, public.product_images, public.product_variants,
  public.inventory, public.product_sources to anon, authenticated;
grant select, insert, update, delete on public.categories, public.product_images,
  public.product_variants, public.suppliers, public.product_sources to authenticated;
grant insert, update, delete on public.products to authenticated;
grant select on public.admin_users, public.admin_activity_logs, public.stock_movements
  to authenticated;
grant insert, update, delete on public.admin_users to authenticated;
grant usage, select on sequence public.admin_activity_logs_id_seq to authenticated;
grant usage, select on sequence public.stock_movements_id_seq to authenticated;

create index categories_parent_idx on public.categories(parent_id);
create index categories_active_sort_idx on public.categories(sort_position) where active;
create index products_category_active_sort_idx
  on public.products(category_id, sort_position) where active;
create index product_images_product_sort_idx on public.product_images(product_id, sort_position);
create index product_variants_product_active_sort_idx
  on public.product_variants(product_id, sort_position) where active;
create index product_sources_supplier_idx on public.product_sources(supplier_id)
  where supplier_id is not null;
create index stock_movements_variant_created_idx
  on public.stock_movements(variant_id, created_at desc);
create index stock_movements_admin_idx on public.stock_movements(admin_user_id);
create index admin_activity_logs_admin_created_idx
  on public.admin_activity_logs(admin_user_id, created_at desc);

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('product-images', 'product-images', true, 5242880, array['image/jpeg', 'image/png', 'image/webp']),
  ('source-images', 'source-images', true, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

create policy product_media_admin_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id in ('product-images', 'source-images')
    and (select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager']))
  );
create policy product_media_admin_update on storage.objects
  for update to authenticated
  using (
    bucket_id in ('product-images', 'source-images')
    and (select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager']))
  )
  with check (
    bucket_id in ('product-images', 'source-images')
    and (select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager']))
  );
create policy product_media_admin_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id in ('product-images', 'source-images')
    and (select private.has_admin_role(array['super_admin', 'operations', 'inventory_manager']))
  );
